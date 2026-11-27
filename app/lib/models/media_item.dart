enum MediaPlatform {
  youtube,
  tiktok,
  instagram,
  facebook,
  twitter,
  reddit,
  vimeo,
  dailymotion,
  pinterest,
  soundcloud,
  direct,
  web,
}

extension MediaPlatformX on MediaPlatform {
  String get displayNameAr {
    switch (this) {
      case MediaPlatform.youtube:
        return 'يوتيوب';
      case MediaPlatform.tiktok:
        return 'تيك توك';
      case MediaPlatform.instagram:
        return 'إنستغرام';
      case MediaPlatform.facebook:
        return 'فيسبوك';
      case MediaPlatform.twitter:
        return 'إكس (تويتر)';
      case MediaPlatform.reddit:
        return 'ريديت';
      case MediaPlatform.vimeo:
        return 'فيميو';
      case MediaPlatform.dailymotion:
        return 'ديلي موشن';
      case MediaPlatform.pinterest:
        return 'بنترست';
      case MediaPlatform.soundcloud:
        return 'ساوند كلاود';
      case MediaPlatform.direct:
        return 'رابط مباشر';
      case MediaPlatform.web:
        return 'ويب';
    }
  }

  static MediaPlatform fromName(String? value) {
    if (value == null) return MediaPlatform.web;
    for (final p in MediaPlatform.values) {
      if (p.name == value) return p;
    }
    return MediaPlatform.web;
  }
}

class MediaFormatOption {
  const MediaFormatOption({
    required this.id,
    required this.label,
    required this.qualityLabel,
    required this.extension,
    required this.mimeType,
    required this.isAudioOnly,
    required this.isMuxed,
    required this.downloadUrl,
    this.fileSizeBytes,
    this.audioUrl,
    this.headers = const <String, String>{},
    this.bitrate,
  });

  final String id;
  final String label;
  final String qualityLabel;
  final String extension;
  final String mimeType;
  final bool isAudioOnly;
  final bool isMuxed;
  final int? fileSizeBytes;
  final String downloadUrl;
  final String? audioUrl;
  final Map<String, String> headers;
  final int? bitrate;

  MediaFormatOption copyWith({
    String? id,
    String? label,
    String? qualityLabel,
    String? extension,
    String? mimeType,
    bool? isAudioOnly,
    bool? isMuxed,
    int? fileSizeBytes,
    String? downloadUrl,
    String? audioUrl,
    Map<String, String>? headers,
    int? bitrate,
  }) {
    return MediaFormatOption(
      id: id ?? this.id,
      label: label ?? this.label,
      qualityLabel: qualityLabel ?? this.qualityLabel,
      extension: extension ?? this.extension,
      mimeType: mimeType ?? this.mimeType,
      isAudioOnly: isAudioOnly ?? this.isAudioOnly,
      isMuxed: isMuxed ?? this.isMuxed,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      audioUrl: audioUrl ?? this.audioUrl,
      headers: headers ?? this.headers,
      bitrate: bitrate ?? this.bitrate,
    );
  }
}

class ExtractedMedia {
  const ExtractedMedia({
    required this.originalUrl,
    required this.title,
    required this.platform,
    required this.formats,
    this.author = '',
    this.thumbnailUrl,
    this.duration,
    this.isPlaylist = false,
    this.playlistItems = const <SearchResultItem>[],
  });

  final String originalUrl;
  final String title;
  final String author;
  final String? thumbnailUrl;
  final Duration? duration;
  final MediaPlatform platform;
  final List<MediaFormatOption> formats;
  final bool isPlaylist;
  final List<SearchResultItem> playlistItems;
}

class SearchResultItem {
  const SearchResultItem({
    required this.id,
    required this.title,
    required this.url,
    required this.platform,
    this.author = '',
    this.thumbnailUrl,
    this.duration,
    this.viewsText,
  });

  final String id;
  final String title;
  final String author;
  final String? thumbnailUrl;
  final Duration? duration;
  final String url;
  final String? viewsText;
  final MediaPlatform platform;
}
