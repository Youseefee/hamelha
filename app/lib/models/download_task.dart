import 'media_item.dart';

enum DownloadStatus {
  queued,
  downloading,
  saving,
  completed,
  failed,
  cancelled,
}

extension DownloadStatusX on DownloadStatus {
  static DownloadStatus fromName(String? value) {
    if (value == null) return DownloadStatus.queued;
    for (final s in DownloadStatus.values) {
      if (s.name == value) return s;
    }
    return DownloadStatus.queued;
  }
}

class DownloadTask {
  const DownloadTask({
    required this.id,
    required this.title,
    required this.platform,
    required this.sourceUrl,
    required this.downloadUrl,
    required this.qualityLabel,
    required this.extension,
    required this.isAudioOnly,
    required this.createdAt,
    this.author = '',
    this.thumbnailUrl,
    this.filePath,
    this.publicDisplayPath,
    this.totalBytes = 0,
    this.receivedBytes = 0,
    this.speedBytesPerSec = 0,
    this.status = DownloadStatus.queued,
    this.errorMessage,
    this.completedAt,
  });

  final String id;
  final String title;
  final String author;
  final MediaPlatform platform;
  final String? thumbnailUrl;
  final String sourceUrl;
  final String downloadUrl;
  final String qualityLabel;
  final String extension;
  final bool isAudioOnly;
  final String? filePath;
  final String? publicDisplayPath;
  final int totalBytes;
  final int receivedBytes;
  final double speedBytesPerSec;
  final DownloadStatus status;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? completedAt;

  double get progress {
    if (status == DownloadStatus.completed) return 1.0;
    if (totalBytes <= 0) return 0.0;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  bool get isActive =>
      status == DownloadStatus.queued ||
      status == DownloadStatus.downloading ||
      status == DownloadStatus.saving;

  DownloadTask copyWith({
    String? id,
    String? title,
    String? author,
    MediaPlatform? platform,
    String? thumbnailUrl,
    String? sourceUrl,
    String? downloadUrl,
    String? qualityLabel,
    String? extension,
    bool? isAudioOnly,
    String? filePath,
    String? publicDisplayPath,
    int? totalBytes,
    int? receivedBytes,
    double? speedBytesPerSec,
    DownloadStatus? status,
    String? errorMessage,
    bool clearError = false,
    DateTime? createdAt,
    DateTime? completedAt,
  }) {
    return DownloadTask(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      platform: platform ?? this.platform,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      qualityLabel: qualityLabel ?? this.qualityLabel,
      extension: extension ?? this.extension,
      isAudioOnly: isAudioOnly ?? this.isAudioOnly,
      filePath: filePath ?? this.filePath,
      publicDisplayPath: publicDisplayPath ?? this.publicDisplayPath,
      totalBytes: totalBytes ?? this.totalBytes,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      speedBytesPerSec: speedBytesPerSec ?? this.speedBytesPerSec,
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'author': author,
      'platform': platform.name,
      'thumbnailUrl': thumbnailUrl,
      'sourceUrl': sourceUrl,
      'downloadUrl': downloadUrl,
      'qualityLabel': qualityLabel,
      'extension': extension,
      'isAudioOnly': isAudioOnly,
      'filePath': filePath,
      'publicDisplayPath': publicDisplayPath,
      'totalBytes': totalBytes,
      'receivedBytes': receivedBytes,
      'speedBytesPerSec': speedBytesPerSec,
      'status': status.name,
      'errorMessage': errorMessage,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  factory DownloadTask.fromJson(Map<String, dynamic> json) {
    return DownloadTask(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      author: json['author'] as String? ?? '',
      platform: MediaPlatformX.fromName(json['platform'] as String?),
      thumbnailUrl: json['thumbnailUrl'] as String?,
      sourceUrl: json['sourceUrl'] as String? ?? '',
      downloadUrl: json['downloadUrl'] as String? ?? '',
      qualityLabel: json['qualityLabel'] as String? ?? '',
      extension: json['extension'] as String? ?? 'mp4',
      isAudioOnly: json['isAudioOnly'] as bool? ?? false,
      filePath: json['filePath'] as String?,
      publicDisplayPath: json['publicDisplayPath'] as String?,
      totalBytes: (json['totalBytes'] as num?)?.toInt() ?? 0,
      receivedBytes: (json['receivedBytes'] as num?)?.toInt() ?? 0,
      speedBytesPerSec: (json['speedBytesPerSec'] as num?)?.toDouble() ?? 0,
      status: DownloadStatusX.fromName(json['status'] as String?),
      errorMessage: json['errorMessage'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
    );
  }
}
