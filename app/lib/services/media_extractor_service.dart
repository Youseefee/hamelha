import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/models.dart';

class BrowserExtractionRequiredException implements Exception {
  final String url;
  final String message;

  const BrowserExtractionRequiredException(this.url, this.message);

  @override
  String toString() => message;
}

class MediaExtractorService {
  MediaExtractorService({Dio? dio, YoutubeExplode? yt})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 30),
                followRedirects: true,
                maxRedirects: 8,
                headers: const <String, String>{
                  'User-Agent': _mobileUserAgent,
                  'Accept-Language': 'ar,en-US;q=0.9,en;q=0.8',
                },
              ),
            ),
        _yt = yt ?? YoutubeExplode();

  static const String _mobileUserAgent =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';

  static const Set<String> _directExtensions = <String>{
    'mp4',
    'mkv',
    'webm',
    'mov',
    'mp3',
    'm4a',
    'wav',
    'aac',
    'ogg',
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'pdf',
    'zip',
  };

  static const Set<String> _audioExtensions = <String>{
    'mp3',
    'm4a',
    'wav',
    'aac',
    'ogg',
  };

  static final RegExp _urlRegex = RegExp(
    r'https?://[^\s<>"{}|\\^`\[\]]+',
    caseSensitive: false,
  );

  final Dio _dio;
  final YoutubeExplode _yt;
  final Map<String, StreamInfo> _youtubeStreamCache = <String, StreamInfo>{};
  final Map<String, StreamInfo> _youtubeAudioStreamCache =
      <String, StreamInfo>{};

  MediaPlatform detectPlatform(String url) {
    final normalized = _normalizeUrl(url);
    final uri = Uri.tryParse(normalized);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return MediaPlatform.web;
    }

    final host = uri.host.toLowerCase();
    final pathExt = _extractExtension(uri.path);

    if (host == 'youtu.be' ||
        host.endsWith('.youtu.be') ||
        host == 'youtube.com' ||
        host.endsWith('.youtube.com') ||
        host == 'youtube-nocookie.com' ||
        host.endsWith('.youtube-nocookie.com')) {
      return MediaPlatform.youtube;
    }
    if (host == 'tiktok.com' || host.endsWith('.tiktok.com')) {
      return MediaPlatform.tiktok;
    }
    if (host == 'instagram.com' ||
        host.endsWith('.instagram.com') ||
        host == 'instagr.am') {
      return MediaPlatform.instagram;
    }
    if (host == 'facebook.com' ||
        host.endsWith('.facebook.com') ||
        host == 'fb.watch' ||
        host == 'fb.com' ||
        host.endsWith('.fb.com')) {
      return MediaPlatform.facebook;
    }
    if (host == 'twitter.com' ||
        host.endsWith('.twitter.com') ||
        host == 'x.com' ||
        host.endsWith('.x.com') ||
        host == 't.co') {
      return MediaPlatform.twitter;
    }
    if (host == 'reddit.com' ||
        host.endsWith('.reddit.com') ||
        host == 'redd.it') {
      return MediaPlatform.reddit;
    }
    if (host == 'vimeo.com' || host.endsWith('.vimeo.com')) {
      return MediaPlatform.vimeo;
    }
    if (host == 'dailymotion.com' ||
        host.endsWith('.dailymotion.com') ||
        host == 'dai.ly') {
      return MediaPlatform.dailymotion;
    }
    if (host == 'pinterest.com' ||
        host.endsWith('.pinterest.com') ||
        host == 'pin.it') {
      return MediaPlatform.pinterest;
    }
    if (host == 'soundcloud.com' ||
        host.endsWith('.soundcloud.com') ||
        host == 'snd.sc') {
      return MediaPlatform.soundcloud;
    }
    if (pathExt != null && _directExtensions.contains(pathExt)) {
      return MediaPlatform.direct;
    }
    return MediaPlatform.web;
  }

  String? extractUrlFromText(String rawText) {
    final match = _urlRegex.firstMatch(rawText);
    if (match == null) return null;
    var candidate = match.group(0) ?? '';
    candidate = candidate.replaceAll(RegExp(r'[),.;!?،؛]+$'), '');
    return candidate.isEmpty ? null : candidate;
  }

  bool looksLikeUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty || trimmed.contains(RegExp(r'\s'))) {
      return false;
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final uri = Uri.tryParse(trimmed);
      return uri != null && uri.host.contains('.');
    }
    if (trimmed.contains('.') && !trimmed.startsWith('.')) {
      final uri = Uri.tryParse('https://$trimmed');
      return uri != null &&
          uri.host.contains('.') &&
          uri.host.split('.').last.length >= 2;
    }
    return false;
  }

  Future<ExtractedMedia> extract(String url) async {
    final cleanUrl = _normalizeUrl(url);
    final platform = detectPlatform(cleanUrl);

    switch (platform) {
      case MediaPlatform.youtube:
        return _extractYouTube(cleanUrl);
      case MediaPlatform.tiktok:
        return _extractTikTok(cleanUrl);
      case MediaPlatform.twitter:
        return _extractTwitter(cleanUrl);
      case MediaPlatform.reddit:
        return _extractReddit(cleanUrl);
      case MediaPlatform.vimeo:
        return _extractVimeo(cleanUrl);
      case MediaPlatform.dailymotion:
        return _extractDailymotion(cleanUrl);
      case MediaPlatform.instagram:
        return _extractInstagram(cleanUrl);
      case MediaPlatform.facebook:
        return _extractFacebook(cleanUrl);
      case MediaPlatform.direct:
        return _extractDirect(cleanUrl);
      case MediaPlatform.pinterest:
      case MediaPlatform.soundcloud:
      case MediaPlatform.web:
        return _extractGenericWeb(cleanUrl, platform);
    }
  }

  Future<List<SearchResultItem>> searchYouTube(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const <SearchResultItem>[];

    final searchList = await _yt.search.search(trimmed);
    final results = <SearchResultItem>[];
    for (final video in searchList.take(15)) {
      results.add(
        SearchResultItem(
          id: video.id.value,
          title: video.title,
          author: video.author,
          thumbnailUrl: video.thumbnails.highResUrl,
          duration: video.duration,
          url: video.url,
          viewsText: _formatViewsAr(video.engagement.viewCount),
          platform: MediaPlatform.youtube,
        ),
      );
    }
    return results;
  }

  Stream<List<int>>? openYoutubeStream(MediaFormatOption option) {
    final info = _youtubeStreamCache[option.id];
    if (info == null) return null;
    return _yt.videos.streamsClient.get(info);
  }

  Stream<List<int>>? openYoutubeAudioStream(MediaFormatOption option) {
    final info = _youtubeAudioStreamCache[option.id];
    if (info == null) return null;
    return _yt.videos.streamsClient.get(info);
  }

  void dispose() {
    _youtubeStreamCache.clear();
    _youtubeAudioStreamCache.clear();
    _yt.close();
    _dio.close();
  }

  // ---------------------------------------------------------------------------
  // YouTube
  // ---------------------------------------------------------------------------

  Future<ExtractedMedia> _extractYouTube(String url) async {
    final uri = Uri.tryParse(url);
    final listId = uri?.queryParameters['list'];
    final hasVideoParam = uri?.queryParameters['v']?.isNotEmpty == true ||
        (uri?.host.contains('youtu.be') == true);
    if (listId != null &&
        listId.isNotEmpty &&
        (!hasVideoParam || (uri?.path.contains('/playlist') == true))) {
      return extractYouTubePlaylist(url);
    }

    final videoId = VideoId(url);

    // Fetch video metadata and stream manifest in parallel!
    // Use fast AndroidVR/iOS clients first (no slow base.js deciphering),
    // falling back to default clients only if needed.
    final videoFuture = _yt.videos.get(videoId);
    final manifestFuture = _getFastYoutubeManifest(videoId);
    final results = await Future.wait<Object>(<Future<Object>>[
      videoFuture,
      manifestFuture,
    ]);
    final video = results[0] as Video;
    final manifest = results[1] as StreamManifest;

    final options = <MediaFormatOption>[];

    // Prepare audio-only streams first so we can pair best M4A audio with
    // high-resolution MP4 video-only streams (480p, 720p, 1080p, 1440p, 2160p).
    final audioStreams = manifest.audioOnly.toList()
      ..sort(
        (a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond),
      );
    final mp4Audio = audioStreams
        .where((s) => s.container.name.toLowerCase() == 'mp4')
        .toList();
    final bestMp4Audio = mp4Audio.isNotEmpty ? mp4Audio.first : null;

    // Collect muxed streams by height first (usually 360p).
    final videoOptions = <MediaFormatOption>[];
    final seenHeights = <int>{};

    final muxed = manifest.muxed.toList()
      ..sort((a, b) {
        final hDiff =
            b.videoResolution.height.compareTo(a.videoResolution.height);
        if (hDiff != 0) return hDiff;
        return b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond);
      });

    for (final stream in muxed) {
      final height = stream.videoResolution.height;
      if (height > 0 && !seenHeights.add(height)) continue;
      final optionId = 'yt:${video.id.value}:${stream.tag}';
      _youtubeStreamCache[optionId] = stream;
      final qualityLabel = height > 0 ? '${height}p' : stream.qualityLabel;
      final ext = stream.container.name.toLowerCase();
      final label = _youtubeVideoLabel(height, qualityLabel, ext);

      videoOptions.add(
        MediaFormatOption(
          id: optionId,
          label: label,
          qualityLabel: qualityLabel,
          extension: ext,
          mimeType: _mimeForExtension(ext),
          isAudioOnly: false,
          isMuxed: true,
          fileSizeBytes: stream.size.totalBytes,
          downloadUrl: stream.url.toString(),
          bitrate: stream.bitrate.bitsPerSecond,
        ),
      );
    }

    // Add adaptive MP4 video-only streams paired with best M4A audio for native
    // Android MediaMuxer merging (unlocks 480p, 720p, 1080p, 1440p, 2160p!).
    if (bestMp4Audio != null) {
      final mp4VideoOnly = manifest.videoOnly
          .where((s) => s.container.name.toLowerCase() == 'mp4')
          .toList()
        ..sort((a, b) {
          final hDiff =
              b.videoResolution.height.compareTo(a.videoResolution.height);
          if (hDiff != 0) return hDiff;
          // Prefer AVC/H.264 (codec starting with avc1) for universal Android
          // MediaMuxer & hardware player compatibility, then highest bitrate.
          final aAvc = a.videoCodec.toLowerCase().startsWith('avc') ? 1 : 0;
          final bAvc = b.videoCodec.toLowerCase().startsWith('avc') ? 1 : 0;
          if (aAvc != bAvc) return bAvc.compareTo(aAvc);
          return b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond);
        });

      for (final stream in mp4VideoOnly) {
        final height = stream.videoResolution.height;
        if (height <= 0 || !seenHeights.add(height)) continue;
        final optionId = 'yt:${video.id.value}:${stream.tag}+${bestMp4Audio.tag}';
        _youtubeStreamCache[optionId] = stream;
        _youtubeAudioStreamCache[optionId] = bestMp4Audio;
        final qualityLabel = '${height}p';
        final label = _youtubeVideoLabel(height, qualityLabel, 'mp4');

        videoOptions.add(
          MediaFormatOption(
            id: optionId,
            label: label,
            qualityLabel: qualityLabel,
            extension: 'mp4',
            mimeType: 'video/mp4',
            isAudioOnly: false,
            isMuxed: false,
            fileSizeBytes:
                stream.size.totalBytes + bestMp4Audio.size.totalBytes,
            downloadUrl: stream.url.toString(),
            audioUrl: bestMp4Audio.url.toString(),
            bitrate: stream.bitrate.bitsPerSecond,
          ),
        );
      }
    }

    // Sort all video qualities highest resolution first (2160p -> 144p).
    videoOptions.sort((a, b) {
      final ha = int.tryParse(a.qualityLabel.replaceAll('p', '')) ?? 0;
      final hb = int.tryParse(b.qualityLabel.replaceAll('p', '')) ?? 0;
      return hb.compareTo(ha);
    });
    options.addAll(videoOptions);

    // Audio-only streams: best M4A/MP4 audio + best WebM audio.
    if (bestMp4Audio != null) {
      final optionId = 'yt:${video.id.value}:${bestMp4Audio.tag}';
      _youtubeStreamCache[optionId] = bestMp4Audio;
      final kbps = (bestMp4Audio.bitrate.bitsPerSecond / 1000).round();
      options.add(
        MediaFormatOption(
          id: optionId,
          label: 'صوت عالي الجودة • M4A',
          qualityLabel: '${kbps}kbps',
          extension: 'm4a',
          mimeType: 'audio/mp4',
          isAudioOnly: true,
          isMuxed: false,
          fileSizeBytes: bestMp4Audio.size.totalBytes,
          downloadUrl: bestMp4Audio.url.toString(),
          bitrate: bestMp4Audio.bitrate.bitsPerSecond,
        ),
      );
    }

    final webmAudio = audioStreams
        .where((s) => s.container.name.toLowerCase() == 'webm')
        .toList();
    if (webmAudio.isNotEmpty) {
      final bestWebmAudio = webmAudio.first;
      final optionId = 'yt:${video.id.value}:${bestWebmAudio.tag}';
      _youtubeStreamCache[optionId] = bestWebmAudio;
      final kbps = (bestWebmAudio.bitrate.bitsPerSecond / 1000).round();
      options.add(
        MediaFormatOption(
          id: optionId,
          label: 'صوت متوازن • WebM',
          qualityLabel: '${kbps}kbps',
          extension: 'webm',
          mimeType: 'audio/webm',
          isAudioOnly: true,
          isMuxed: false,
          fileSizeBytes: bestWebmAudio.size.totalBytes,
          downloadUrl: bestWebmAudio.url.toString(),
          bitrate: bestWebmAudio.bitrate.bitsPerSecond,
        ),
      );
    }

    if (options.isEmpty) {
      throw BrowserExtractionRequiredException(
        url,
        'تعذر استخراج روابط البث المباشر من يوتيوب، جرّب فتحه في المتصفح المدمج.',
      );
    }

    return ExtractedMedia(
      originalUrl: url,
      title: video.title,
      author: video.author,
      thumbnailUrl: video.thumbnails.highResUrl,
      duration: video.duration,
      platform: MediaPlatform.youtube,
      formats: options,
    );
  }

  /// Extracts a YouTube playlist (up to 50 videos) for batch downloading.
  Future<ExtractedMedia> extractYouTubePlaylist(String url) async {
    final playlistId = PlaylistId(url);
    final playlistFuture = _yt.playlists.get(playlistId);
    final videosFuture = _yt.playlists.getVideos(playlistId).take(50).toList();
    final results = await Future.wait<Object>(<Future<Object>>[
      playlistFuture,
      videosFuture,
    ]);
    final playlist = results[0] as Playlist;
    final videos = results[1] as List<Video>;

    final items = videos
        .map(
          (v) => SearchResultItem(
            id: v.id.value,
            title: v.title,
            author: v.author,
            thumbnailUrl: v.thumbnails.highResUrl,
            duration: v.duration,
            url: v.url,
            platform: MediaPlatform.youtube,
          ),
        )
        .toList(growable: false);

    if (items.isEmpty) {
      throw Exception('قائمة التشغيل فارغة أو غير متاحة.');
    }

    return ExtractedMedia(
      originalUrl: url,
      title: playlist.title.isNotEmpty ? playlist.title : 'قائمة تشغيل يوتيوب',
      author: playlist.author,
      thumbnailUrl: items.first.thumbnailUrl,
      platform: MediaPlatform.youtube,
      isPlaylist: true,
      playlistItems: items,
      formats: const <MediaFormatOption>[
        MediaFormatOption(
          id: 'pl:1080p',
          label: 'جودة Full HD 1080p • MP4',
          qualityLabel: '1080p',
          extension: 'mp4',
          mimeType: 'video/mp4',
          isAudioOnly: false,
          isMuxed: false,
          downloadUrl: '',
        ),
        MediaFormatOption(
          id: 'pl:720p',
          label: 'جودة HD 720p • MP4',
          qualityLabel: '720p',
          extension: 'mp4',
          mimeType: 'video/mp4',
          isAudioOnly: false,
          isMuxed: false,
          downloadUrl: '',
        ),
        MediaFormatOption(
          id: 'pl:480p',
          label: 'جودة 480p • MP4',
          qualityLabel: '480p',
          extension: 'mp4',
          mimeType: 'video/mp4',
          isAudioOnly: false,
          isMuxed: false,
          downloadUrl: '',
        ),
        MediaFormatOption(
          id: 'pl:360p',
          label: 'جودة سريعة 360p • MP4',
          qualityLabel: '360p',
          extension: 'mp4',
          mimeType: 'video/mp4',
          isAudioOnly: false,
          isMuxed: true,
          downloadUrl: '',
        ),
        MediaFormatOption(
          id: 'pl:audio',
          label: 'صوت فقط • M4A',
          qualityLabel: 'صوت M4A',
          extension: 'm4a',
          mimeType: 'audio/mp4',
          isAudioOnly: true,
          isMuxed: false,
          downloadUrl: '',
        ),
      ],
    );
  }

  /// Resolves the best matching format option for a single YouTube video inside a playlist.
  Future<MediaFormatOption?> resolveYouTubeOptionForQuality(
    String videoUrl,
    String preferredQuality,
  ) async {
    final extracted = await _extractYouTube(videoUrl);
    if (extracted.formats.isEmpty) return null;
    if (preferredQuality == 'audio') {
      return extracted.formats.firstWhere(
        (f) => f.isAudioOnly,
        orElse: () => extracted.formats.first,
      );
    }
    final videos =
        extracted.formats.where((f) => !f.isAudioOnly).toList(growable: false);
    if (videos.isEmpty) return extracted.formats.first;
    final targetHeight =
        int.tryParse(preferredQuality.replaceAll('p', '')) ?? 720;
    for (final v in videos) {
      final h = int.tryParse(v.qualityLabel.replaceAll('p', '')) ?? 0;
      if (h > 0 && h <= targetHeight) return v;
    }
    return videos.last;
  }

  Future<StreamManifest> _getFastYoutubeManifest(VideoId videoId) async {
    try {
      final fast = await _yt.videos.streamsClient.getManifest(
        videoId,
        ytClients: <YoutubeApiClient>[
          YoutubeApiClient.androidVr,
          YoutubeApiClient.ios,
        ],
      );
      if (fast.streams.isNotEmpty) return fast;
    } catch (_) {
      // Fall back to default client chain below.
    }
    return _yt.videos.streamsClient.getManifest(videoId);
  }

  static String _youtubeVideoLabel(int height, String qualityLabel, String ext) {
    final upper = ext.toUpperCase();
    if (height >= 2160) return 'فيديو 4K $qualityLabel • $upper';
    if (height >= 1440) return 'فيديو 2K $qualityLabel • $upper';
    if (height >= 1080) return 'فيديو Full HD $qualityLabel • $upper';
    if (height >= 720) return 'فيديو HD $qualityLabel • $upper';
    return 'فيديو $qualityLabel • $upper';
  }

  // ---------------------------------------------------------------------------
  // Instagram (Reels, Posts, Carousels, TV) — Fast Parallel Extraction
  // ---------------------------------------------------------------------------

  Future<ExtractedMedia> _extractInstagram(String url) async {
    // Handle share links / redirects (/share/r/..., /share/p/...) first if needed
    var targetUrl = url;
    if (url.contains('/share/')) {
      try {
        final headResp = await _dio.get<String>(
          url,
          options: Options(
            receiveTimeout: const Duration(seconds: 8),
            headers: const <String, String>{'User-Agent': _desktopUserAgent},
            responseType: ResponseType.plain,
            validateStatus: (s) => s != null && s < 500,
          ),
        );
        final resolved = headResp.realUri.toString();
        if (resolved.contains('instagram.com/')) {
          targetUrl = resolved;
        }
      } catch (_) {}
    }

    final codeMatch = RegExp(
      r'instagram\.com/(?:[^/]+/)?(?:p|reel|reels|tv)/([A-Za-z0-9_-]+)',
      caseSensitive: false,
    ).firstMatch(targetUrl);

    if (codeMatch != null) {
      final shortcode = codeMatch.group(1)!;
      // True first-winner race: resolves IMMEDIATELY as soon as ANY strategy succeeds!
      final winner = await _firstNonNull(<Future<ExtractedMedia?>>[
        _extractInstagramGraphql(shortcode, url),
        _extractInstagramEmbed(shortcode, url),
        _extractInstagramMobileApi(shortcode, url),
        _extractInstagramWebJson(shortcode, url),
      ]);
      if (winner != null && winner.formats.isNotEmpty) {
        return winner;
      }
    }

    // Last fast HTML check with desktop headers (skipping slow HEAD)
    try {
      final resp = await _dio.get<String>(
        targetUrl,
        options: Options(
          receiveTimeout: const Duration(seconds: 8),
          headers: const <String, String>{
            'User-Agent': _desktopUserAgent,
            'Accept-Language': 'en-US,en;q=0.9',
          },
          responseType: ResponseType.plain,
          validateStatus: (s) => s != null && s < 500,
        ),
      );
      final parsed = _parseInstagramHtml(resp.data ?? '', url);
      if (parsed != null) return parsed;
    } catch (_) {}

    throw BrowserExtractionRequiredException(
      url,
      'هذا المنشور على إنستغرام قد يكون خاصاً أو يتطلب تسجيل الدخول. افتحه في المتصفح المدمج لالتقاط الفيديو مباشرة.',
    );
  }

  /// Races multiple futures and returns the first non-null result immediately.
  Future<T?> _firstNonNull<T>(List<Future<T?>> futures) {
    if (futures.isEmpty) return Future<T?>.value(null);
    final completer = Completer<T?>();
    var remaining = futures.length;

    for (final f in futures) {
      f.then((value) {
        if (value != null && !completer.isCompleted) {
          completer.complete(value);
          return;
        }
        remaining--;
        if (remaining == 0 && !completer.isCompleted) {
          completer.complete(null);
        }
      }).catchError((_) {
        remaining--;
        if (remaining == 0 && !completer.isCompleted) {
          completer.complete(null);
        }
      });
    }
    return completer.future;
  }

  Future<ExtractedMedia?> _extractInstagramMobileApi(
    String shortcode,
    String originalUrl,
  ) async {
    final mediaId = _instagramShortcodeToId(shortcode);
    if (mediaId == null) return null;
    try {
      final resp = await _dio.get<dynamic>(
        'https://i.instagram.com/api/v1/media/$mediaId/info/',
        options: Options(
          receiveTimeout: const Duration(seconds: 8),
          headers: const <String, String>{
            'User-Agent':
                'Instagram 275.0.0.27.98 Android (33/13; 420dpi; 1080x2400; Google/google; Pixel 7; panther; panther; en_US)',
            'X-IG-App-ID': '936619743392459',
          },
          validateStatus: (s) => s != null && s < 500,
        ),
      );
      final root = _asMap(resp.data);
      final items = root?['items'];
      if (items is List && items.isNotEmpty) {
        final item = _asMap(items.first);
        if (item != null) {
          return _parseInstagramApiItem(item, originalUrl);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<ExtractedMedia?> _extractInstagramWebJson(
    String shortcode,
    String originalUrl,
  ) async {
    try {
      final resp = await _dio.get<dynamic>(
        'https://www.instagram.com/p/$shortcode/?__a=1&__d=dis',
        options: Options(
          receiveTimeout: const Duration(seconds: 8),
          headers: const <String, String>{
            'User-Agent': _desktopUserAgent,
            'X-IG-App-ID': '936619743392459',
            'X-Requested-With': 'XMLHttpRequest',
          },
          validateStatus: (s) => s != null && s < 500,
        ),
      );
      final root = _asMap(resp.data);
      final items = root?['items'];
      if (items is List && items.isNotEmpty) {
        final item = _asMap(items.first);
        if (item != null) {
          return _parseInstagramApiItem(item, originalUrl);
        }
      }
    } catch (_) {}
    return null;
  }

  ExtractedMedia? _parseInstagramApiItem(
    Map<String, dynamic> item,
    String originalUrl,
  ) {
    final formats = <MediaFormatOption>[];
    final user = _asMap(item['user']);
    final author = (user?['username'] as String?) ?? '';
    final caption = _asMap(item['caption']);
    final rawTitle = (caption?['text'] as String?)?.trim();
    final title = (rawTitle != null && rawTitle.isNotEmpty)
        ? rawTitle.split('\n').first
        : 'فيديو إنستغرام';

    String? thumb;
    final imgCandidates = _asMap(item['image_versions2'])?['candidates'];
    if (imgCandidates is List && imgCandidates.isNotEmpty) {
      thumb = _asMap(imgCandidates.first)?['url'] as String?;
    }

    final versions = item['video_versions'];
    if (versions is List && versions.isNotEmpty) {
      final best = _asMap(versions.first);
      final url = best?['url'] as String?;
      if (url != null && url.startsWith('http')) {
        formats.add(
          MediaFormatOption(
            id: 'ig:api:0',
            label: 'فيديو إنستغرام HD • MP4',
            qualityLabel: 'HD',
            extension: 'mp4',
            mimeType: 'video/mp4',
            isAudioOnly: false,
            isMuxed: true,
            downloadUrl: url,
            headers: const <String, String>{'User-Agent': _desktopUserAgent},
          ),
        );
      }
    }

    final carousel = item['carousel_media'];
    if (carousel is List) {
      var idx = 1;
      for (final c in carousel) {
        final cMap = _asMap(c);
        if (cMap == null) continue;
        final cVids = cMap['video_versions'];
        if (cVids is List && cVids.isNotEmpty) {
          final vUrl = _asMap(cVids.first)?['url'] as String?;
          if (vUrl != null && vUrl.startsWith('http')) {
            formats.add(
              MediaFormatOption(
                id: 'ig:api:v$idx',
                label: 'فيديو ($idx) • MP4',
                qualityLabel: 'HD #$idx',
                extension: 'mp4',
                mimeType: 'video/mp4',
                isAudioOnly: false,
                isMuxed: true,
                downloadUrl: vUrl,
                headers: const <String, String>{
                  'User-Agent': _desktopUserAgent,
                },
              ),
            );
          }
        }
        idx++;
      }
    }

    if (formats.isEmpty) return null;
    return ExtractedMedia(
      originalUrl: originalUrl,
      title: title,
      author: author,
      thumbnailUrl: thumb,
      platform: MediaPlatform.instagram,
      formats: formats,
    );
  }

  static String? _instagramShortcodeToId(String shortcode) {
    const alphabet =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
    var id = BigInt.zero;
    final base = BigInt.from(64);
    for (var i = 0; i < shortcode.length; i++) {
      final idx = alphabet.indexOf(shortcode[i]);
      if (idx < 0) return null;
      id = id * base + BigInt.from(idx);
    }
    return id.toString();
  }

  Future<ExtractedMedia?> _extractInstagramGraphql(
    String shortcode,
    String originalUrl,
  ) async {
    const docIds = <String>['8845758582119845', '10015901848480474'];
    for (final docId in docIds) {
      try {
        final resp = await _dio.post<dynamic>(
          'https://www.instagram.com/graphql/query',
          data: <String, String>{
            'variables': jsonEncode(<String, dynamic>{'shortcode': shortcode}),
            'doc_id': docId,
            'lsd': 'AVqbxe3J_YA',
          },
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            sendTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 10),
            headers: const <String, String>{
              'User-Agent': _desktopUserAgent,
              'X-IG-App-ID': '936619743392459',
              'X-FB-LSD': 'AVqbxe3J_YA',
              'X-ASBD-ID': '129477',
              'Origin': 'https://www.instagram.com',
              'Referer': 'https://www.instagram.com/',
            },
            validateStatus: (s) => s != null && s < 500,
          ),
        );

        final root = _asMap(resp.data);
        final data = _asMap(root?['data']);
        final media = _asMap(
          data?['xdt_shortcode_media'] ?? data?['shortcode_media'],
        );
        if (media == null) continue;

        final formats = <MediaFormatOption>[];
        final owner = _asMap(media['owner']);
        final author = (owner?['username'] as String?) ?? '';
        final thumb = media['display_url'] as String?;

        // Extract caption title
        String title = 'فيديو إنستغرام';
        final captionMap = _asMap(media['edge_media_to_caption']);
        final captionEdges = captionMap?['edges'];
        if (captionEdges is List && captionEdges.isNotEmpty) {
          final node = _asMap(_asMap(captionEdges.first)?['node']);
          final text = (node?['text'] as String?)?.trim();
          if (text != null && text.isNotEmpty) {
            title = text.split('\n').first;
          }
        }

        // Single video
        final videoUrl = media['video_url'] as String?;
        if (videoUrl != null && videoUrl.startsWith('http')) {
          formats.add(
            MediaFormatOption(
              id: 'ig:gql:0',
              label: 'فيديو إنستغرام HD • MP4',
              qualityLabel: 'HD',
              extension: 'mp4',
              mimeType: 'video/mp4',
              isAudioOnly: false,
              isMuxed: true,
              downloadUrl: videoUrl,
              headers: const <String, String>{'User-Agent': _desktopUserAgent},
            ),
          );
        }

        // Carousel items (sidecar)
        final sidecar = _asMap(media['edge_sidecar_to_children']);
        final edges = sidecar?['edges'];
        if (edges is List) {
          var idx = 1;
          for (final edge in edges) {
            final node = _asMap(_asMap(edge)?['node']);
            if (node == null) continue;
            final childVideo = node['video_url'] as String?;
            final childImg = node['display_url'] as String?;
            if (childVideo != null && childVideo.startsWith('http')) {
              formats.add(
                MediaFormatOption(
                  id: 'ig:gql:v$idx',
                  label: 'فيديو ($idx) • MP4',
                  qualityLabel: 'HD #$idx',
                  extension: 'mp4',
                  mimeType: 'video/mp4',
                  isAudioOnly: false,
                  isMuxed: true,
                  downloadUrl: childVideo,
                  headers: const <String, String>{
                    'User-Agent': _desktopUserAgent,
                  },
                ),
              );
            } else if (childImg != null && childImg.startsWith('http')) {
              formats.add(
                MediaFormatOption(
                  id: 'ig:gql:i$idx',
                  label: 'صورة ($idx) • JPG',
                  qualityLabel: 'JPG #$idx',
                  extension: 'jpg',
                  mimeType: 'image/jpeg',
                  isAudioOnly: false,
                  isMuxed: true,
                  downloadUrl: childImg,
                  headers: const <String, String>{
                    'User-Agent': _desktopUserAgent,
                  },
                ),
              );
            }
            idx++;
          }
        }

        // Single photo fallback if not a video
        if (formats.isEmpty && thumb != null && thumb.startsWith('http')) {
          formats.add(
            MediaFormatOption(
              id: 'ig:gql:img',
              label: 'صورة إنستغرام عالية الدقة • JPG',
              qualityLabel: 'HD',
              extension: 'jpg',
              mimeType: 'image/jpeg',
              isAudioOnly: false,
              isMuxed: true,
              downloadUrl: thumb,
              headers: const <String, String>{'User-Agent': _desktopUserAgent},
            ),
          );
        }

        if (formats.isNotEmpty) {
          return ExtractedMedia(
            originalUrl: originalUrl,
            title: title,
            author: author,
            thumbnailUrl: thumb,
            platform: MediaPlatform.instagram,
            formats: formats,
          );
        }
      } catch (_) {}
    }
    return null;
  }

  Future<ExtractedMedia?> _extractInstagramEmbed(
    String shortcode,
    String originalUrl,
  ) async {
    try {
      final resp = await _dio.get<String>(
        'https://www.instagram.com/p/$shortcode/embed/captioned/',
        options: Options(
          receiveTimeout: const Duration(seconds: 10),
          headers: const <String, String>{
            'User-Agent': _desktopUserAgent,
            'Accept-Language': 'en-US,en;q=0.9',
          },
          responseType: ResponseType.plain,
          validateStatus: (s) => s != null && s < 500,
        ),
      );
      return _parseInstagramHtml(resp.data ?? '', originalUrl);
    } catch (_) {
      return null;
    }
  }

  ExtractedMedia? _parseInstagramHtml(String html, String originalUrl) {
    if (html.isEmpty) return null;

    final formats = <MediaFormatOption>[];
    final seenUrls = <String>{};

    for (final re in <RegExp>[
      RegExp(r'"video_url"\s*:\s*"([^"]+)"'),
      RegExp(r'"playable_url"\s*:\s*"([^"]+)"'),
      RegExp(
          r'"video_versions"\s*:\s*\[\s*\{[^\}]*?"url"\s*:\s*"([^"]+)"'),
      RegExp(
        r'''<meta[^>]+property=["']og:video(?::secure_url)?["'][^>]+content=["']([^"']+)["']''',
        caseSensitive: false,
      ),
    ]) {
      for (final m in re.allMatches(html)) {
        final raw = m.group(1);
        if (raw == null || raw.isEmpty) continue;
        final cleaned = _unescapeMetaString(raw);
        if (cleaned.startsWith('http') && seenUrls.add(cleaned)) {
          final idx = formats.length + 1;
          formats.add(
            MediaFormatOption(
              id: 'ig:html:$idx',
              label: idx == 1
                  ? 'فيديو إنستغرام HD • MP4'
                  : 'فيديو إنستغرام ($idx) • MP4',
              qualityLabel: idx == 1 ? 'HD' : 'HD #$idx',
              extension: 'mp4',
              mimeType: 'video/mp4',
              isAudioOnly: false,
              isMuxed: true,
              downloadUrl: cleaned,
              headers: const <String, String>{'User-Agent': _desktopUserAgent},
            ),
          );
        }
      }
    }

    if (formats.isEmpty) return null;

    final title = _matchMeta(html, 'og:title') ?? 'فيديو إنستغرام';
    final thumb = _matchMeta(html, 'og:image');

    return ExtractedMedia(
      originalUrl: originalUrl,
      title: title,
      thumbnailUrl: thumb,
      platform: MediaPlatform.instagram,
      formats: formats,
    );
  }

  // ---------------------------------------------------------------------------
  // Facebook (Videos, Reels, Watch, fb.watch, share/v, share/r)
  // ---------------------------------------------------------------------------

  static const String _desktopUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36';

  Future<ExtractedMedia> _extractFacebook(String url) async {
    final headers = <String, String>{
      'User-Agent': _desktopUserAgent,
      'Accept':
          'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
      'Accept-Language': 'en-US,en;q=0.9,ar;q=0.8',
      'Sec-Fetch-Dest': 'document',
      'Sec-Fetch-Mode': 'navigate',
      'Sec-Fetch-Site': 'none',
      'Upgrade-Insecure-Requests': '1',
    };

    try {
      // Normalize m.facebook.com / web.facebook.com to www.facebook.com for rich HTML JSON.
      var targetUrl = url
          .replaceFirst('://m.facebook.com/', '://www.facebook.com/')
          .replaceFirst('://mbasic.facebook.com/', '://www.facebook.com/')
          .replaceFirst('://web.facebook.com/', '://www.facebook.com/');

      final resp = await _dio.get<String>(
        targetUrl,
        options: Options(
          headers: headers,
          responseType: ResponseType.plain,
          validateStatus: (s) => s != null && s < 500,
        ),
      );
      final html = resp.data ?? '';
      final parsed = _parseFacebookHtml(html, url);
      if (parsed != null) return parsed;

      // Secondary attempt: Facebook embed endpoint if a numeric video ID is present.
      final finalUrl = resp.realUri.toString();
      final idMatch = RegExp(
        r'(?:videos/|reel/|watch/\?v=|v=)(\d{8,})',
        caseSensitive: false,
      ).firstMatch('$finalUrl $url');
      if (idMatch != null) {
        final vid = idMatch.group(1)!;
        final embedResp = await _dio.get<String>(
          'https://www.facebook.com/video/embed?video_id=$vid',
          options: Options(
            headers: headers,
            responseType: ResponseType.plain,
            validateStatus: (s) => s != null && s < 500,
          ),
        );
        final embedParsed = _parseFacebookHtml(embedResp.data ?? '', url);
        if (embedParsed != null) return embedParsed;
      }
    } catch (_) {
      // Fall through to browser prompt below.
    }

    throw BrowserExtractionRequiredException(
      url,
      'هذا الفيديو على فيسبوك قد يكون خاصاً أو يتطلب تسجيل الدخول. افتحه في المتصفح المدمج لالتقاطه مباشرة.',
    );
  }

  ExtractedMedia? _parseFacebookHtml(String html, String originalUrl) {
    if (html.isEmpty) return null;

    String? pickFirst(List<RegExp> patterns) {
      for (final re in patterns) {
        final m = re.firstMatch(html);
        if (m != null && m.groupCount >= 1) {
          final raw = m.group(1);
          if (raw != null && raw.isNotEmpty) {
            final cleaned = _unescapeFacebookUrl(raw);
            if (cleaned.startsWith('http')) return cleaned;
          }
        }
      }
      return null;
    }

    final hdUrl = pickFirst(<RegExp>[
      RegExp(r'"browser_native_hd_url"\s*:\s*"([^"]+)"'),
      RegExp(r'"playable_url_quality_hd"\s*:\s*"([^"]+)"'),
      RegExp(r'"hd_src_no_ratelimit"\s*:\s*"([^"]+)"'),
      RegExp(r'"hd_src"\s*:\s*"([^"]+)"'),
    ]);

    final sdUrl = pickFirst(<RegExp>[
      RegExp(r'"browser_native_sd_url"\s*:\s*"([^"]+)"'),
      RegExp(r'"playable_url"\s*:\s*"([^"]+)"'),
      RegExp(r'"sd_src_no_ratelimit"\s*:\s*"([^"]+)"'),
      RegExp(r'"sd_src"\s*:\s*"([^"]+)"'),
      RegExp(
        r'''<meta[^>]+property=["']og:video(?::secure_url)?["'][^>]+content=["']([^"']+)["']''',
        caseSensitive: false,
      ),
    ]);

    final formats = <MediaFormatOption>[];
    if (hdUrl != null) {
      formats.add(
        MediaFormatOption(
          id: 'fb:hd',
          label: 'فيديو فيسبوك HD • MP4',
          qualityLabel: 'HD',
          extension: 'mp4',
          mimeType: 'video/mp4',
          isAudioOnly: false,
          isMuxed: true,
          downloadUrl: hdUrl,
          headers: const <String, String>{'User-Agent': _desktopUserAgent},
        ),
      );
    }
    if (sdUrl != null && sdUrl != hdUrl) {
      formats.add(
        MediaFormatOption(
          id: 'fb:sd',
          label: 'فيديو فيسبوك SD • MP4',
          qualityLabel: 'SD',
          extension: 'mp4',
          mimeType: 'video/mp4',
          isAudioOnly: false,
          isMuxed: true,
          downloadUrl: sdUrl,
          headers: const <String, String>{'User-Agent': _desktopUserAgent},
        ),
      );
    }

    if (formats.isEmpty) return null;

    final titleMatch = RegExp(
      r'''<meta[^>]+property=["']og:title["'][^>]+content=["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(html);
    final thumbMatch = RegExp(
      r'''<meta[^>]+property=["']og:image["'][^>]+content=["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(html);

    final rawTitle = titleMatch?.group(1)?.trim();
    final title = (rawTitle == null ||
            rawTitle.isEmpty ||
            rawTitle.toLowerCase() == 'facebook')
        ? 'فيديو فيسبوك'
        : _decodeHtmlEntities(rawTitle);
    final thumb = thumbMatch?.group(1) != null
        ? _decodeHtmlEntities(thumbMatch!.group(1)!)
        : null;

    return ExtractedMedia(
      originalUrl: originalUrl,
      title: title,
      thumbnailUrl: thumb,
      platform: MediaPlatform.facebook,
      formats: formats,
    );
  }

  static String _unescapeFacebookUrl(String raw) {
    var out = raw
        .replaceAll(r'\/', '/')
        .replaceAll(r'\u0025', '%')
        .replaceAll(r'\u0026', '&')
        .replaceAll(r'\u003d', '=')
        .replaceAll(r'\u003D', '=')
        .replaceAll(r'\u003f', '?')
        .replaceAll(r'\u003F', '?')
        .replaceAll('&amp;', '&');
    return out;
  }

  // ---------------------------------------------------------------------------
  // TikTok
  // ---------------------------------------------------------------------------

  Future<ExtractedMedia> _extractTikTok(String url) async {
    try {
      final resp = await _dio.get<dynamic>(
        'https://www.tikwm.com/api/',
        queryParameters: <String, dynamic>{
          'url': url,
          'hd': 1,
        },
      );
      final data = _asMap(resp.data);
      final payload = _asMap(data?['data']);
      if (payload != null) {
        final title = (payload['title'] as String?)?.trim();
        final authorMap = _asMap(payload['author']);
        final author = (authorMap?['nickname'] as String?) ??
            (authorMap?['unique_id'] as String?) ??
            '';
        final cover = payload['cover'] as String? ??
            payload['origin_cover'] as String?;
        final durationSec = (payload['duration'] as num?)?.toInt();

        final formats = <MediaFormatOption>[];
        final hdPlay = payload['hdplay'] as String?;
        final play = payload['play'] as String?;
        final music = payload['music'] as String?;

        if (hdPlay != null && hdPlay.startsWith('http')) {
          formats.add(
            MediaFormatOption(
              id: 'tt:hd',
              label: 'فيديو HD بدون علامة مائية • MP4',
              qualityLabel: 'HD',
              extension: 'mp4',
              mimeType: 'video/mp4',
              isAudioOnly: false,
              isMuxed: true,
              fileSizeBytes: (payload['hd_size'] as num?)?.toInt(),
              downloadUrl: hdPlay,
            ),
          );
        }
        if (play != null && play.startsWith('http') && play != hdPlay) {
          formats.add(
            MediaFormatOption(
              id: 'tt:sd',
              label: 'فيديو عادي بدون علامة مائية • MP4',
              qualityLabel: 'SD',
              extension: 'mp4',
              mimeType: 'video/mp4',
              isAudioOnly: false,
              isMuxed: true,
              fileSizeBytes: (payload['size'] as num?)?.toInt(),
              downloadUrl: play,
            ),
          );
        }
        if (music != null && music.startsWith('http')) {
          formats.add(
            MediaFormatOption(
              id: 'tt:audio',
              label: 'صوت فقط • MP3',
              qualityLabel: 'MP3',
              extension: 'mp3',
              mimeType: 'audio/mpeg',
              isAudioOnly: true,
              isMuxed: false,
              downloadUrl: music,
            ),
          );
        }

        if (formats.isNotEmpty) {
          return ExtractedMedia(
            originalUrl: url,
            title: (title == null || title.isEmpty) ? 'فيديو تيك توك' : title,
            author: author,
            thumbnailUrl: cover,
            duration: durationSec != null && durationSec > 0
                ? Duration(seconds: durationSec)
                : null,
            platform: MediaPlatform.tiktok,
            formats: formats,
          );
        }
      }
    } catch (_) {
      // Fall back to HTML scraping below.
    }

    try {
      return await _extractGenericWeb(url, MediaPlatform.tiktok);
    } on BrowserExtractionRequiredException {
      throw BrowserExtractionRequiredException(
        url,
        'يرجى فتح الرابط في المتصفح المدمج لالتقاط الفيديو مباشرة.',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // X / Twitter
  // ---------------------------------------------------------------------------

  Future<ExtractedMedia> _extractTwitter(String url) async {
    final match = RegExp(
      r'(?:twitter\.com|x\.com)/([^/]+)/status/(\d+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (match == null) {
      return _extractGenericWeb(url, MediaPlatform.twitter);
    }

    final user = match.group(1)!;
    final statusId = match.group(2)!;
    try {
      final resp = await _dio.get<dynamic>(
        'https://api.vxtwitter.com/$user/status/$statusId',
      );
      final data = _asMap(resp.data);
      if (data != null) {
        final text = (data['text'] as String?)?.trim();
        final author = (data['user_name'] as String?) ?? user;
        final mediaExtended = data['media_extended'];
        final formats = <MediaFormatOption>[];
        String? thumb;

        if (mediaExtended is List) {
          var idx = 0;
          for (final item in mediaExtended) {
            final map = _asMap(item);
            if (map == null) continue;
            final mediaUrl = map['url'] as String?;
            if (mediaUrl == null || !mediaUrl.startsWith('http')) continue;
            final type = (map['type'] as String? ?? '').toLowerCase();
            thumb ??= map['thumbnail_url'] as String? ?? mediaUrl;

            if (type == 'video' || type == 'gif') {
              formats.add(
                MediaFormatOption(
                  id: 'x:vid:$idx',
                  label: 'فيديو • MP4${idx > 0 ? ' (${idx + 1})' : ''}',
                  qualityLabel: 'MP4',
                  extension: 'mp4',
                  mimeType: 'video/mp4',
                  isAudioOnly: false,
                  isMuxed: true,
                  downloadUrl: mediaUrl,
                ),
              );
            } else if (type == 'image') {
              final ext = _extractExtension(Uri.tryParse(mediaUrl)?.path ?? '') ??
                  'jpg';
              formats.add(
                MediaFormatOption(
                  id: 'x:img:$idx',
                  label: 'صورة عالية الدقة • ${ext.toUpperCase()}',
                  qualityLabel: ext.toUpperCase(),
                  extension: ext,
                  mimeType: _mimeForExtension(ext),
                  isAudioOnly: false,
                  isMuxed: true,
                  downloadUrl: mediaUrl,
                ),
              );
            }
            idx++;
          }
        }

        if (formats.isNotEmpty) {
          return ExtractedMedia(
            originalUrl: url,
            title: (text == null || text.isEmpty) ? 'منشور إكس' : text,
            author: author,
            thumbnailUrl: thumb,
            platform: MediaPlatform.twitter,
            formats: formats,
          );
        }
      }
    } catch (_) {
      // Fallback below.
    }

    return _extractGenericWeb(url, MediaPlatform.twitter);
  }

  // ---------------------------------------------------------------------------
  // Reddit
  // ---------------------------------------------------------------------------

  Future<ExtractedMedia> _extractReddit(String url) async {
    try {
      final uri = Uri.parse(url);
      final cleanPath = uri.path.endsWith('/')
          ? uri.path.substring(0, uri.path.length - 1)
          : uri.path;
      final jsonUrl = '${uri.scheme}://${uri.host}$cleanPath.json';

      final resp = await _dio.get<dynamic>(
        jsonUrl,
        options: Options(
          headers: const <String, String>{
            'User-Agent': 'android:com.hammelni.app:v2.0.0',
          },
        ),
      );
      if (resp.data is List && (resp.data as List).isNotEmpty) {
        final listing = _asMap((resp.data as List).first);
        final listingData = _asMap(listing?['data']);
        final children = listingData?['children'];
        if (children is List && children.isNotEmpty) {
          final post = _asMap(_asMap(children.first)?['data']);
          if (post != null) {
            final title = (post['title'] as String?)?.trim() ?? 'منشور ريديت';
            final author = (post['author'] as String?) ?? '';
            final thumb = (post['thumbnail'] as String?)?.startsWith('http') ==
                    true
                ? post['thumbnail'] as String
                : null;
            final formats = <MediaFormatOption>[];

            final secureMedia = _asMap(post['secure_media']);
            final redditVideo = _asMap(secureMedia?['reddit_video']);
            final fallbackUrl = redditVideo?['fallback_url'] as String?;
            if (fallbackUrl != null && fallbackUrl.startsWith('http')) {
              final height = (redditVideo?['height'] as num?)?.toInt();
              final q = height != null && height > 0 ? '${height}p' : 'HD';
              formats.add(
                MediaFormatOption(
                  id: 'reddit:vid',
                  label: 'فيديو ريديت $q • MP4',
                  qualityLabel: q,
                  extension: 'mp4',
                  mimeType: 'video/mp4',
                  isAudioOnly: false,
                  isMuxed: true,
                  downloadUrl: fallbackUrl.replaceAll('&amp;', '&'),
                ),
              );
            }

            final postUrl = post['url_overridden_by_dest'] as String?;
            if (formats.isEmpty &&
                postUrl != null &&
                postUrl.startsWith('http')) {
              final ext = _extractExtension(Uri.tryParse(postUrl)?.path ?? '');
              if (ext != null && _directExtensions.contains(ext)) {
                formats.add(
                  MediaFormatOption(
                    id: 'reddit:direct',
                    label: 'ملف ريديت • ${ext.toUpperCase()}',
                    qualityLabel: ext.toUpperCase(),
                    extension: ext,
                    mimeType: _mimeForExtension(ext),
                    isAudioOnly: _audioExtensions.contains(ext),
                    isMuxed: true,
                    downloadUrl: postUrl,
                  ),
                );
              }
            }

            if (formats.isNotEmpty) {
              return ExtractedMedia(
                originalUrl: url,
                title: title,
                author: author,
                thumbnailUrl: thumb,
                platform: MediaPlatform.reddit,
                formats: formats,
              );
            }
          }
        }
      }
    } catch (_) {
      // Fallback below.
    }

    return _extractGenericWeb(url, MediaPlatform.reddit);
  }

  // ---------------------------------------------------------------------------
  // Vimeo
  // ---------------------------------------------------------------------------

  Future<ExtractedMedia> _extractVimeo(String url) async {
    final idMatch = RegExp(r'vimeo\.com/(?:video/)?(\d+)').firstMatch(url);
    if (idMatch == null) {
      return _extractGenericWeb(url, MediaPlatform.vimeo);
    }

    final videoId = idMatch.group(1)!;
    try {
      final resp = await _dio.get<dynamic>(
        'https://player.vimeo.com/video/$videoId/config',
      );
      final data = _asMap(resp.data);
      final video = _asMap(data?['video']);
      final request = _asMap(data?['request']);
      final files = _asMap(request?['files']);
      final progressive = files?['progressive'];

      if (progressive is List && progressive.isNotEmpty) {
        final entries = progressive
            .map(_asMap)
            .whereType<Map<String, dynamic>>()
            .toList()
          ..sort((a, b) {
            final ha = (a['height'] as num?)?.toInt() ?? 0;
            final hb = (b['height'] as num?)?.toInt() ?? 0;
            return hb.compareTo(ha);
          });

        final formats = <MediaFormatOption>[];
        for (var i = 0; i < entries.length; i++) {
          final entry = entries[i];
          final dlUrl = entry['url'] as String?;
          if (dlUrl == null || !dlUrl.startsWith('http')) continue;
          final quality = (entry['quality'] as String?) ??
              '${(entry['height'] as num?)?.toInt() ?? 0}p';
          formats.add(
            MediaFormatOption(
              id: 'vimeo:$videoId:$i',
              label: 'فيديو $quality • MP4',
              qualityLabel: quality,
              extension: 'mp4',
              mimeType: 'video/mp4',
              isAudioOnly: false,
              isMuxed: true,
              downloadUrl: dlUrl,
            ),
          );
        }

        if (formats.isNotEmpty) {
          final thumbs = _asMap(video?['thumbs']);
          final thumb = (thumbs?['base'] ?? thumbs?['640']) as String?;
          final owner = _asMap(video?['owner']);
          final durationSec = (video?['duration'] as num?)?.toInt();
          return ExtractedMedia(
            originalUrl: url,
            title: (video?['title'] as String?) ?? 'فيديو فيميو',
            author: (owner?['name'] as String?) ?? '',
            thumbnailUrl: thumb,
            duration: durationSec != null && durationSec > 0
                ? Duration(seconds: durationSec)
                : null,
            platform: MediaPlatform.vimeo,
            formats: formats,
          );
        }
      }
    } catch (_) {
      // Fallback below.
    }

    return _extractGenericWeb(url, MediaPlatform.vimeo);
  }

  // ---------------------------------------------------------------------------
  // Dailymotion
  // ---------------------------------------------------------------------------

  Future<ExtractedMedia> _extractDailymotion(String url) async {
    final idMatch = RegExp(
      r'(?:dailymotion\.com/video/|dai\.ly/)([a-zA-Z0-9]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (idMatch == null) {
      return _extractGenericWeb(url, MediaPlatform.dailymotion);
    }

    final videoId = idMatch.group(1)!;
    try {
      final resp = await _dio.get<dynamic>(
        'https://www.dailymotion.com/player/metadata/video/$videoId',
      );
      final data = _asMap(resp.data);
      if (data != null) {
        final title = (data['title'] as String?) ?? 'فيديو ديلي موشن';
        final owner = _asMap(data['owner']);
        final author = (owner?['screenname'] as String?) ?? '';
        final poster = data['poster_url'] as String?;
        final durationSec = (data['duration'] as num?)?.toInt();
        final qualities = _asMap(data['qualities']);
        final formats = <MediaFormatOption>[];

        if (qualities != null) {
          for (final entry in qualities.entries) {
            final list = entry.value;
            if (list is! List) continue;
            for (final item in list) {
              final map = _asMap(item);
              final streamUrl = map?['url'] as String?;
              final type = (map?['type'] as String? ?? '').toLowerCase();
              if (streamUrl == null || !streamUrl.startsWith('http')) continue;
              if (type.contains('mp4') || streamUrl.contains('.mp4')) {
                final q = entry.key == 'auto' ? 'HD' : '${entry.key}p';
                formats.add(
                  MediaFormatOption(
                    id: 'dm:$videoId:${entry.key}',
                    label: 'فيديو $q • MP4',
                    qualityLabel: q,
                    extension: 'mp4',
                    mimeType: 'video/mp4',
                    isAudioOnly: false,
                    isMuxed: true,
                    downloadUrl: streamUrl,
                  ),
                );
              }
            }
          }
        }

        if (formats.isNotEmpty) {
          return ExtractedMedia(
            originalUrl: url,
            title: title,
            author: author,
            thumbnailUrl: poster,
            duration: durationSec != null && durationSec > 0
                ? Duration(seconds: durationSec)
                : null,
            platform: MediaPlatform.dailymotion,
            formats: formats,
          );
        }
      }
    } catch (_) {
      // Fallback below.
    }

    return _extractGenericWeb(url, MediaPlatform.dailymotion);
  }

  // ---------------------------------------------------------------------------
  // Direct Media URL
  // ---------------------------------------------------------------------------

  Future<ExtractedMedia> _extractDirect(String url) async {
    final uri = Uri.parse(url);
    var ext = _extractExtension(uri.path) ?? 'mp4';
    var mimeType = _mimeForExtension(ext);
    int? contentLength;

    try {
      final head = await _dio.head<dynamic>(url);
      final ct = head.headers.value('content-type')?.split(';').first.trim();
      if (ct != null && ct.isNotEmpty) {
        mimeType = ct;
        ext = _extensionForMime(ct) ?? ext;
      }
      final cl = head.headers.value('content-length');
      if (cl != null) {
        contentLength = int.tryParse(cl);
      }
    } catch (_) {
      // Proceed with URL-inferred metadata.
    }

    final rawSegment = uri.pathSegments.isNotEmpty
        ? Uri.decodeComponent(uri.pathSegments.last)
        : 'ملف مباشر';
    final title = rawSegment.replaceAll(RegExp(r'\.[^.]+$'), '');
    final isAudio =
        mimeType.startsWith('audio/') || _audioExtensions.contains(ext);

    return ExtractedMedia(
      originalUrl: url,
      title: title.isEmpty ? 'ملف مباشر' : title,
      platform: MediaPlatform.direct,
      formats: <MediaFormatOption>[
        MediaFormatOption(
          id: 'direct:0',
          label: isAudio
              ? 'ملف صوتي مباشر • ${ext.toUpperCase()}'
              : 'ملف مباشر • ${ext.toUpperCase()}',
          qualityLabel: ext.toUpperCase(),
          extension: ext,
          mimeType: mimeType,
          isAudioOnly: isAudio,
          isMuxed: !isAudio,
          fileSizeBytes: contentLength,
          downloadUrl: url,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Generic Web / Instagram / Facebook / Pinterest / SoundCloud
  // ---------------------------------------------------------------------------

  Future<ExtractedMedia> _extractGenericWeb(
    String url,
    MediaPlatform platform,
  ) async {
    // First check if HEAD reveals direct media.
    try {
      final head = await _dio.head<dynamic>(url);
      final ct =
          head.headers.value('content-type')?.split(';').first.trim() ?? '';
      if (ct.startsWith('video/') ||
          ct.startsWith('audio/') ||
          ct.startsWith('image/')) {
        return await _extractDirect(url);
      }
    } catch (_) {
      // Continue to HTML fetch.
    }

    try {
      final resp = await _dio.get<String>(
        url,
        options: Options(responseType: ResponseType.plain),
      );
      final html = resp.data ?? '';
      if (html.isNotEmpty) {
        final title = _matchMeta(html, 'og:title') ??
            _matchHtmlTitle(html) ??
            platform.displayNameAr;
        final thumb = _matchMeta(html, 'og:image') ??
            _matchMeta(html, 'twitter:image');

        final foundUrls = <String>{};
        for (final prop in const <String>[
          'og:video:secure_url',
          'og:video:url',
          'og:video',
          'twitter:player:stream',
        ]) {
          final val = _matchMeta(html, prop);
          if (val != null && val.startsWith('http')) {
            foundUrls.add(_unescapeUrl(val));
          }
        }

        // JSON-LD contentUrl
        for (final match in RegExp(
          r'"contentUrl"\s*:\s*"(https?:[^"]+)"',
          caseSensitive: false,
        ).allMatches(html)) {
          final candidate = _unescapeUrl(match.group(1)!);
          if (candidate.startsWith('http')) {
            foundUrls.add(candidate);
          }
        }

        // Direct media URLs embedded in HTML
        for (final match in RegExp(
          r'https?://[^\s"<>\\]+\.(?:mp4|m4a|mp3)(?:\?[^\s"<>\\]*)?',
          caseSensitive: false,
        ).allMatches(html)) {
          final candidate = _unescapeUrl(match.group(0)!);
          if (candidate.startsWith('http')) {
            foundUrls.add(candidate);
          }
          if (foundUrls.length >= 6) break;
        }

        if (foundUrls.isNotEmpty) {
          final formats = <MediaFormatOption>[];
          var index = 0;
          for (final mediaUrl in foundUrls) {
            final ext = _extractExtension(Uri.tryParse(mediaUrl)?.path ?? '') ??
                'mp4';
            final isAudio = _audioExtensions.contains(ext);
            formats.add(
              MediaFormatOption(
                id: 'web:$index',
                label: isAudio
                    ? 'صوت • ${ext.toUpperCase()}'
                    : 'فيديو • ${ext.toUpperCase()}${index > 0 ? ' (${index + 1})' : ''}',
                qualityLabel: ext.toUpperCase(),
                extension: ext,
                mimeType: _mimeForExtension(ext),
                isAudioOnly: isAudio,
                isMuxed: !isAudio,
                downloadUrl: mediaUrl,
              ),
            );
            index++;
          }

          return ExtractedMedia(
            originalUrl: url,
            title: title,
            thumbnailUrl: thumb,
            platform: platform,
            formats: formats,
          );
        }
      }
    } catch (_) {
      // Throw BrowserExtractionRequiredException below.
    }

    throw BrowserExtractionRequiredException(
      url,
      'هذه المنصة تحتاج إلى عرض الصفحة داخل المتصفح المدمج لالتقاط رابط الفيديو.',
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  String _normalizeUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'https://$trimmed';
  }

  String? _extractExtension(String path) {
    final clean = path.split('?').first.split('#').first;
    final dot = clean.lastIndexOf('.');
    if (dot == -1 || dot == clean.length - 1) return null;
    final ext = clean.substring(dot + 1).toLowerCase();
    if (ext.length > 5) return null;
    return ext;
  }

  static String _unescapeMetaString(String raw) {
    return raw
        .replaceAll(r'\\/', '/')
        .replaceAll(r'\/', '/')
        .replaceAll(r'\\u0025', '%')
        .replaceAll(r'\u0025', '%')
        .replaceAll(r'\\u0026', '&')
        .replaceAll(r'\u0026', '&')
        .replaceAll(r'\\u003d', '=')
        .replaceAll(r'\u003d', '=')
        .replaceAll(r'\u003D', '=')
        .replaceAll(r'\\u003f', '?')
        .replaceAll(r'\u003f', '?')
        .replaceAll(r'\u003F', '?')
        .replaceAll('&amp;', '&');
  }

  Map<String, dynamic>? _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) {
      return data.map((key, value) => MapEntry(key.toString(), value));
    }
    if (data is String) {
      try {
        var cleaned = data.trim();
        if (cleaned.startsWith('for (;;);')) {
          cleaned = cleaned.substring('for (;;);'.length).trim();
        }
        final decoded = jsonDecode(cleaned);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }
    return null;
  }

  String? _matchMeta(String html, String property) {
    final escaped = RegExp.escape(property);
    final p1 = RegExp(
      '<meta[^>]+(?:property|name)=["\']$escaped["\'][^>]+content=["\']([^"\']+)["\']',
      caseSensitive: false,
    );
    final m1 = p1.firstMatch(html);
    if (m1 != null) return _decodeHtmlEntities(m1.group(1)!).trim();

    final p2 = RegExp(
      '<meta[^>]+content=["\']([^"\']+)["\'][^>]+(?:property|name)=["\']$escaped["\']',
      caseSensitive: false,
    );
    final m2 = p2.firstMatch(html);
    if (m2 != null) return _decodeHtmlEntities(m2.group(1)!).trim();
    return null;
  }

  String? _matchHtmlTitle(String html) {
    final match = RegExp(
      r'<title[^>]*>([^<]+)</title>',
      caseSensitive: false,
    ).firstMatch(html);
    if (match == null) return null;
    return _decodeHtmlEntities(match.group(1)!).trim();
  }

  String _decodeHtmlEntities(String input) {
    return input
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
  }

  String _unescapeUrl(String input) {
    return _decodeHtmlEntities(input)
        .replaceAll(r'\/', '/')
        .replaceAll(r'\u0026', '&');
  }

  String _formatViewsAr(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)} مليون مشاهدة';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)} ألف مشاهدة';
    }
    return '$count مشاهدة';
  }

  static String _mimeForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'mp4':
        return 'video/mp4';
      case 'mkv':
        return 'video/x-matroska';
      case 'webm':
        return 'video/webm';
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
      case 'gif':
        return 'image/gif';
      case 'pdf':
        return 'application/pdf';
      case 'zip':
        return 'application/zip';
      default:
        return 'application/octet-stream';
    }
  }

  static String? _extensionForMime(String mime) {
    switch (mime.toLowerCase()) {
      case 'video/mp4':
        return 'mp4';
      case 'video/webm':
        return 'webm';
      case 'video/x-matroska':
        return 'mkv';
      case 'video/quicktime':
        return 'mov';
      case 'audio/mpeg':
        return 'mp3';
      case 'audio/mp4':
      case 'audio/x-m4a':
        return 'm4a';
      case 'audio/wav':
        return 'wav';
      case 'audio/aac':
        return 'aac';
      case 'audio/ogg':
        return 'ogg';
      case 'image/jpeg':
        return 'jpg';
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      case 'image/gif':
        return 'gif';
      default:
        return null;
    }
  }
}
