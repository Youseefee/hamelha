import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'android_bridge.dart';
import 'media_extractor_service.dart';

class DownloadManagerService extends ChangeNotifier {
  DownloadManagerService({required this.extractor, Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 25),
                receiveTimeout: const Duration(minutes: 15),
                followRedirects: true,
              ),
            );

  static const String _storageKey = 'hammelni_downloads_v1';

  final MediaExtractorService extractor;
  final Dio _dio;

  final List<DownloadTask> _tasks = <DownloadTask>[];
  final Map<String, CancelToken> _cancelTokens = <String, CancelToken>{};
  final Map<String, StreamSubscription<List<int>>> _ytSubscriptions =
      <String, StreamSubscription<List<int>>>{};
  final Map<String, MediaFormatOption> _taskOptions =
      <String, MediaFormatOption>{};
  final Map<String, bool> _taskSaveToPublic = <String, bool>{};
  final Set<String> _cancelledIds = <String>{};
  final List<String> _pendingQueue = <String>[];
  int _runningCount = 0;
  static const int _maxConcurrentDownloads = 2;

  List<DownloadTask> get tasks => List<DownloadTask>.unmodifiable(_tasks);

  List<DownloadTask> get activeTasks =>
      _tasks.where((t) => t.isActive).toList(growable: false);

  List<DownloadTask> get completedTasks => _tasks
      .where((t) => t.status == DownloadStatus.completed)
      .toList(growable: false);

  int get activeCount => _tasks.where((t) => t.isActive).length;

  /// Sanitizes a title into a safe cross-platform filename without extension.
  static String sanitizeFileName(String input) {
    var cleaned = input
        .replaceAll(RegExp(r'[\\/:*?"<>|\r\n\t]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    cleaned = cleaned.replaceAll(RegExp(r'^[.\s]+|[.\s]+$'), '');
    if (cleaned.isEmpty) {
      cleaned = 'hammelni_${DateTime.now().millisecondsSinceEpoch}';
    }
    if (cleaned.length > 80) {
      cleaned = cleaned.substring(0, 80).trim();
    }
    return cleaned;
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      _tasks.clear();
      var dirty = false;
      for (final item in decoded) {
        if (item is! Map) continue;
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        var task = DownloadTask.fromJson(map);
        if (task.status == DownloadStatus.downloading ||
            task.status == DownloadStatus.saving ||
            task.status == DownloadStatus.queued) {
          task = task.copyWith(
            status: DownloadStatus.failed,
            speedBytesPerSec: 0,
            errorMessage: 'توقف التحميل — اضغط إعادة المحاولة',
          );
          dirty = true;
        }
        _tasks.add(task);
      }
      _tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (dirty) {
        await _persist();
      }
      notifyListeners();
    } catch (_) {
      // Ignore corrupt storage gracefully.
    }
  }

  Future<DownloadTask> enqueueDownload(
    ExtractedMedia media,
    MediaFormatOption option, {
    bool saveToPublic = true,
  }) async {
    final taskId =
        'dl_${DateTime.now().microsecondsSinceEpoch}_${_tasks.length}';
    final task = DownloadTask(
      id: taskId,
      title: media.title,
      author: media.author,
      platform: media.platform,
      thumbnailUrl: media.thumbnailUrl,
      sourceUrl: media.originalUrl,
      downloadUrl: option.downloadUrl,
      qualityLabel: option.qualityLabel,
      extension: option.extension,
      isAudioOnly: option.isAudioOnly,
      totalBytes: option.fileSizeBytes ?? 0,
      status: DownloadStatus.queued,
      createdAt: DateTime.now(),
    );

    _tasks.insert(0, task);
    _taskOptions[taskId] = option;
    _taskSaveToPublic[taskId] = saveToPublic;
    await _persist();
    notifyListeners();

    _enqueueExecution(taskId);
    return task;
  }

  /// Enqueues multiple videos from a YouTube playlist with bounded concurrency.
  Future<int> enqueuePlaylistItems({
    required List<SearchResultItem> items,
    required String preferredQuality,
    bool saveToPublic = true,
  }) async {
    if (items.isEmpty) return 0;
    final isAudio = preferredQuality == 'audio';
    final ext = isAudio ? 'm4a' : 'mp4';
    final qualityLabel = isAudio ? 'صوت M4A' : preferredQuality;
    var count = 0;

    for (final item in items.reversed) {
      final taskId =
          'dl_${DateTime.now().microsecondsSinceEpoch}_${_tasks.length}_$count';
      final placeholderOption = MediaFormatOption(
        id: 'yt_pl:$preferredQuality:${item.url}',
        label: '$qualityLabel • ${ext.toUpperCase()}',
        qualityLabel: qualityLabel,
        extension: ext,
        mimeType: isAudio ? 'audio/mp4' : 'video/mp4',
        isAudioOnly: isAudio,
        isMuxed: false,
        downloadUrl: '',
      );

      final task = DownloadTask(
        id: taskId,
        title: item.title,
        author: item.author,
        platform: MediaPlatform.youtube,
        thumbnailUrl: item.thumbnailUrl,
        sourceUrl: item.url,
        downloadUrl: '',
        qualityLabel: qualityLabel,
        extension: ext,
        isAudioOnly: isAudio,
        status: DownloadStatus.queued,
        createdAt: DateTime.now(),
      );

      _tasks.insert(0, task);
      _taskOptions[taskId] = placeholderOption;
      _taskSaveToPublic[taskId] = saveToPublic;
      _pendingQueue.add(taskId);
      count++;
    }

    await _persist();
    notifyListeners();
    _drainQueue();
    return count;
  }

  void _enqueueExecution(String taskId) {
    _pendingQueue.add(taskId);
    _drainQueue();
  }

  void _drainQueue() {
    while (_runningCount < _maxConcurrentDownloads &&
        _pendingQueue.isNotEmpty) {
      final nextId = _pendingQueue.removeAt(0);
      if (_cancelledIds.contains(nextId)) continue;
      final option = _taskOptions[nextId];
      if (option == null) continue;
      final saveToPublic = _taskSaveToPublic[nextId] ?? true;
      _runningCount++;
      unawaited(
        _runDownload(nextId, option: option, saveToPublic: saveToPublic)
            .whenComplete(() {
          if (_runningCount > 0) _runningCount--;
          _drainQueue();
        }),
      );
    }
  }

  Future<DownloadTask> enqueueDirectUrl({
    required String url,
    required String title,
    bool isAudioOnly = false,
    bool saveToPublic = true,
  }) async {
    final uri = Uri.tryParse(url);
    var ext = isAudioOnly ? 'm4a' : 'mp4';
    if (uri != null) {
      final path = uri.path.toLowerCase();
      final dot = path.lastIndexOf('.');
      if (dot != -1 && dot < path.length - 1) {
        final candidate = path.substring(dot + 1);
        if (candidate.length <= 5 && RegExp(r'^[a-z0-9]+$').hasMatch(candidate)) {
          ext = candidate;
        }
      }
    }

    final option = MediaFormatOption(
      id: 'direct_${DateTime.now().microsecondsSinceEpoch}',
      label: isAudioOnly ? 'صوت • ${ext.toUpperCase()}' : 'فيديو • ${ext.toUpperCase()}',
      qualityLabel: ext.toUpperCase(),
      extension: ext,
      mimeType: _mimeForExtension(ext, isAudioOnly: isAudioOnly),
      isAudioOnly: isAudioOnly,
      isMuxed: !isAudioOnly,
      downloadUrl: url,
    );

    final media = ExtractedMedia(
      originalUrl: url,
      title: title.trim().isEmpty ? 'ملف محمّل' : title.trim(),
      platform: extractor.detectPlatform(url),
      formats: <MediaFormatOption>[option],
    );

    return enqueueDownload(media, option, saveToPublic: saveToPublic);
  }

  Future<void> cancelDownload(String taskId) async {
    _cancelledIds.add(taskId);
    _pendingQueue.remove(taskId);
    _cancelTokens.remove(taskId)?.cancel('cancelled_by_user');
    await _ytSubscriptions.remove(taskId)?.cancel();
    await _ytSubscriptions.remove('${taskId}_aud')?.cancel();

    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx != -1) {
      _tasks[idx] = _tasks[idx].copyWith(
        status: DownloadStatus.cancelled,
        speedBytesPerSec: 0,
        errorMessage: 'تم إلغاء التحميل',
      );
      await _persist();
      notifyListeners();
    }
  }

  Future<void> retryDownload(String taskId) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;

    final existing = _tasks[idx];
    _cancelledIds.remove(taskId);
    _tasks[idx] = existing.copyWith(
      status: DownloadStatus.queued,
      receivedBytes: 0,
      speedBytesPerSec: 0,
      clearError: true,
    );
    await _persist();
    notifyListeners();

    final option = _taskOptions[taskId] ??
        MediaFormatOption(
          id: 'retry_$taskId',
          label: existing.qualityLabel,
          qualityLabel: existing.qualityLabel,
          extension: existing.extension,
          mimeType: _mimeForExtension(
            existing.extension,
            isAudioOnly: existing.isAudioOnly,
          ),
          isAudioOnly: existing.isAudioOnly,
          isMuxed: !existing.isAudioOnly,
          fileSizeBytes: existing.totalBytes > 0 ? existing.totalBytes : null,
          downloadUrl: existing.downloadUrl,
        );
    final saveToPublic = _taskSaveToPublic[taskId] ?? true;

    _taskOptions[taskId] = option;
    _taskSaveToPublic[taskId] = saveToPublic;
    _enqueueExecution(taskId);
  }

  Future<void> deleteDownload(String taskId, {bool deleteFile = true}) async {
    await cancelDownload(taskId);
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;

    final task = _tasks.removeAt(idx);
    _taskOptions.remove(taskId);
    _taskSaveToPublic.remove(taskId);
    _cancelledIds.remove(taskId);

    if (deleteFile && task.filePath != null && task.filePath!.isNotEmpty) {
      try {
        final file = File(task.filePath!);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }

    await _persist();
    notifyListeners();
  }

  Future<void> clearCompleted() async {
    _tasks.removeWhere((t) => t.status == DownloadStatus.completed);
    await _persist();
    notifyListeners();
  }

  Future<void> openFile(DownloadTask task) async {
    final path = task.filePath;
    if (path == null || path.isEmpty) return;
    await OpenFilex.open(path);
  }

  Future<void> shareFile(DownloadTask task) async {
    final path = task.filePath;
    if (path == null || path.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(path)],
        text: task.title,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Internal download execution
  // ---------------------------------------------------------------------------

  Future<void> _runDownload(
    String taskId, {
    required MediaFormatOption option,
    required bool saveToPublic,
  }) async {
    final initial = _findTask(taskId);
    if (initial == null || _cancelledIds.contains(taskId)) return;

    try {
      var effectiveOption = option;
      if (effectiveOption.id.startsWith('yt_pl:')) {
        final parts = effectiveOption.id.split(':');
        final preferredQuality = parts.length >= 2 ? parts[1] : '720p';
        final resolved = await extractor.resolveYouTubeOptionForQuality(
          initial.sourceUrl,
          preferredQuality,
        );
        if (resolved == null) {
          throw Exception('تعذر استخراج جودات هذا الفيديو من القائمة');
        }
        effectiveOption = resolved;
        _taskOptions[taskId] = resolved;
        _updateTask(
          taskId,
          (t) => t.copyWith(
            downloadUrl: resolved.downloadUrl,
            qualityLabel: resolved.qualityLabel,
            extension: resolved.extension,
            isAudioOnly: resolved.isAudioOnly,
            totalBytes: resolved.fileSizeBytes ?? 0,
          ),
        );
      }

      if (_cancelledIds.contains(taskId)) return;

      final docsDir = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory('${docsDir.path}/downloads');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final safeBase = sanitizeFileName(initial.title);
      final uniqueSuffix = DateTime.now().millisecondsSinceEpoch % 100000;
      final fileName = '${safeBase}_$uniqueSuffix.${effectiveOption.extension}';
      final targetPath = '${downloadsDir.path}/$fileName';

      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.downloading,
          filePath: targetPath,
          clearError: true,
        ),
      );

      final ytStream = extractor.openYoutubeStream(effectiveOption);
      final ytAudioStream = extractor.openYoutubeAudioStream(effectiveOption);
      if (ytStream != null && ytAudioStream != null) {
        // High-resolution adaptive YouTube video (480p/720p/1080p/1440p/4K):
        // download video & audio tracks, then mux losslessly with Android MediaMuxer.
        final tempVideoPath = '$targetPath.vid.mp4';
        final tempAudioPath = '$targetPath.aud.m4a';
        final totalExpected = effectiveOption.fileSizeBytes ?? 0;
        try {
          // Download video and audio tracks in parallel for faster completion.
          var videoReceived = 0;
          var audioReceived = 0;
          var lastCombined = 0;
          var lastTick = DateTime.now();

          void reportCombined(int vBytes, int aBytes) {
            videoReceived = vBytes;
            audioReceived = aBytes;
            final combined = videoReceived + audioReceived;
            final now = DateTime.now();
            final elapsedMs = now.difference(lastTick).inMilliseconds;
            if (elapsedMs >= 250) {
              final speed = ((combined - lastCombined) * 1000.0) / elapsedMs;
              lastCombined = combined;
              lastTick = now;
              _updateTask(
                taskId,
                (t) => t.copyWith(
                  receivedBytes: combined,
                  totalBytes: totalExpected > 0 ? totalExpected : t.totalBytes,
                  speedBytesPerSec: speed,
                ),
              );
            }
          }

          await Future.wait<int>(<Future<int>>[
            _downloadYoutubeStream(
              taskId: taskId,
              stream: ytStream,
              targetPath: tempVideoPath,
              expectedBytes: totalExpected,
              onBytes: (b) => reportCombined(b, audioReceived),
            ),
            _downloadYoutubeStream(
              taskId: '${taskId}_aud',
              parentTaskId: taskId,
              stream: ytAudioStream,
              targetPath: tempAudioPath,
              expectedBytes: totalExpected,
              onBytes: (b) => reportCombined(videoReceived, b),
            ),
          ]);
          if (_cancelledIds.contains(taskId)) {
            await _tryDeleteFile(tempVideoPath);
            await _tryDeleteFile(tempAudioPath);
            return;
          }

          _updateTask(
            taskId,
            (t) => t.copyWith(
              status: DownloadStatus.saving,
              speedBytesPerSec: 0,
            ),
          );
          final muxedOk = await AndroidBridge.muxMp4(
            videoPath: tempVideoPath,
            audioPath: tempAudioPath,
            outputPath: targetPath,
          );
          if (!muxedOk) {
            throw Exception('تعذر دمج الصوت مع الفيديو لهذه الجودة');
          }
        } finally {
          await _tryDeleteFile(tempVideoPath);
          await _tryDeleteFile(tempAudioPath);
        }
      } else if (ytStream != null) {
        await _downloadYoutubeStream(
          taskId: taskId,
          stream: ytStream,
          targetPath: targetPath,
          expectedBytes: effectiveOption.fileSizeBytes ?? 0,
        );
      } else {
        await _downloadWithDio(
          taskId: taskId,
          option: effectiveOption,
          targetPath: targetPath,
        );
      }

      if (_cancelledIds.contains(taskId)) {
        await _tryDeleteFile(targetPath);
        return;
      }

      final file = File(targetPath);
      final finalSize = await file.exists() ? await file.length() : 0;

      String? publicPath;
      if (saveToPublic) {
        _updateTask(
          taskId,
          (t) => t.copyWith(
            status: DownloadStatus.saving,
            receivedBytes: finalSize,
            totalBytes: finalSize > 0 ? finalSize : t.totalBytes,
            speedBytesPerSec: 0,
          ),
        );
        publicPath = await AndroidBridge.saveToPublicDownloads(
          sourcePath: targetPath,
          fileName: fileName,
          mimeType: effectiveOption.mimeType,
        );
      }

      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.completed,
          filePath: targetPath,
          publicDisplayPath: publicPath ?? 'Download/7mlne/$fileName',
          receivedBytes: finalSize,
          totalBytes: finalSize > 0 ? finalSize : t.totalBytes,
          speedBytesPerSec: 0,
          completedAt: DateTime.now(),
          clearError: true,
        ),
      );
      await _persist();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) || _cancelledIds.contains(taskId)) {
        return;
      }
      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.failed,
          speedBytesPerSec: 0,
          errorMessage: 'فشل التحميل: ${e.message ?? 'خطأ في الاتصال'}',
        ),
      );
      await _persist();
    } catch (e) {
      if (_cancelledIds.contains(taskId)) return;
      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.failed,
          speedBytesPerSec: 0,
          errorMessage: 'فشل التحميل: $e',
        ),
      );
      await _persist();
    } finally {
      _cancelTokens.remove(taskId);
      _ytSubscriptions.remove(taskId);
    }
  }

  Future<int> _downloadYoutubeStream({
    required String taskId,
    String? parentTaskId,
    required Stream<List<int>> stream,
    required String targetPath,
    required int expectedBytes,
    void Function(int bytes)? onBytes,
  }) async {
    final cancelKey = parentTaskId ?? taskId;
    final file = File(targetPath);
    final sink = file.openWrite();
    final completer = Completer<int>();

    var received = 0;
    var lastBytes = 0;
    var lastTick = DateTime.now();

    final sub = stream.listen(
      (chunk) {
        if (_cancelledIds.contains(cancelKey)) return;
        sink.add(chunk);
        received += chunk.length;

        if (onBytes != null) {
          onBytes(received);
          return;
        }

        final now = DateTime.now();
        final elapsedMs = now.difference(lastTick).inMilliseconds;
        if (elapsedMs >= 250) {
          final speed = ((received - lastBytes) * 1000.0) / elapsedMs;
          lastBytes = received;
          lastTick = now;
          _updateTask(
            cancelKey,
            (t) => t.copyWith(
              receivedBytes: received,
              totalBytes: expectedBytes > 0 ? expectedBytes : t.totalBytes,
              speedBytesPerSec: speed,
            ),
          );
        }
      },
      onError: (Object error, StackTrace st) async {
        await sink.close();
        if (!completer.isCompleted) {
          completer.completeError(error, st);
        }
      },
      onDone: () async {
        await sink.flush();
        await sink.close();
        if (!completer.isCompleted) {
          completer.complete(received);
        }
      },
      cancelOnError: true,
    );

    _ytSubscriptions[taskId] = sub;
    return completer.future;
  }

  Future<void> _downloadWithDio({
    required String taskId,
    required MediaFormatOption option,
    required String targetPath,
  }) async {
    final cancelToken = CancelToken();
    _cancelTokens[taskId] = cancelToken;

    var lastBytes = 0;
    var lastTick = DateTime.now();

    final mergedHeaders = <String, String>{
      'Accept': '*/*',
      'Accept-Encoding': 'identity',
      'Connection': 'keep-alive',
      ...option.headers,
    };

    try {
      await _dio.download(
        option.downloadUrl,
        targetPath,
        cancelToken: cancelToken,
        options: Options(headers: mergedHeaders),
        onReceiveProgress: (received, total) {
          final now = DateTime.now();
          final elapsedMs = now.difference(lastTick).inMilliseconds;
          if (elapsedMs >= 250 || (total > 0 && received >= total)) {
            final speed = elapsedMs > 0
                ? ((received - lastBytes) * 1000.0) / elapsedMs
                : 0.0;
            lastBytes = received;
            lastTick = now;
            _updateTask(
              taskId,
              (t) => t.copyWith(
                receivedBytes: received,
                totalBytes: total > 0 ? total : t.totalBytes,
                speedBytesPerSec: speed,
              ),
            );
          }
        },
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) || _cancelledIds.contains(taskId)) rethrow;
      // Retry cleanly once with minimal headers if CDN rejected custom headers (403).
      if (e.response?.statusCode == 403 && option.headers.isNotEmpty) {
        await _dio.download(
          option.downloadUrl,
          targetPath,
          cancelToken: cancelToken,
          onReceiveProgress: (received, total) {
            final now = DateTime.now();
            final elapsedMs = now.difference(lastTick).inMilliseconds;
            if (elapsedMs >= 250 || (total > 0 && received >= total)) {
              final speed = elapsedMs > 0
                  ? ((received - lastBytes) * 1000.0) / elapsedMs
                  : 0.0;
              lastBytes = received;
              lastTick = now;
              _updateTask(
                taskId,
                (t) => t.copyWith(
                  receivedBytes: received,
                  totalBytes: total > 0 ? total : t.totalBytes,
                  speedBytesPerSec: speed,
                ),
              );
            }
          },
        );
      } else {
        rethrow;
      }
    }
  }

  DownloadTask? _findTask(String taskId) {
    for (final t in _tasks) {
      if (t.id == taskId) return t;
    }
    return null;
  }

  void _updateTask(
    String taskId,
    DownloadTask Function(DownloadTask current) transform,
  ) {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    _tasks[idx] = transform(_tasks[idx]);
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_tasks.map((t) => t.toJson()).toList());
      await prefs.setString(_storageKey, encoded);
    } catch (_) {}
  }

  Future<void> _tryDeleteFile(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }

  static String _mimeForExtension(String ext, {bool isAudioOnly = false}) {
    switch (ext.toLowerCase()) {
      case 'mp4':
        return isAudioOnly ? 'audio/mp4' : 'video/mp4';
      case 'mkv':
        return 'video/x-matroska';
      case 'webm':
        return isAudioOnly ? 'audio/webm' : 'video/webm';
      case 'mov':
        return 'video/quicktime';
      case 'mp3':
        return 'audio/mpeg';
      case 'm4a':
        return 'audio/mp4';
      case 'wav':
        return 'audio/wav';
      case 'aac':
        return 'audio/aac';
      case 'ogg':
        return 'audio/ogg';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }
}
