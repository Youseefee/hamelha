class WhatsAppStatusItem {
  const WhatsAppStatusItem({
    required this.uri,
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
    required this.isVideo,
    required this.lastModified,
  });

  final String uri;
  final String name;
  final String mimeType;
  final int sizeBytes;
  final bool isVideo;
  final DateTime lastModified;

  factory WhatsAppStatusItem.fromMap(Map<Object?, Object?> map) {
    final mime = map['mimeType'] as String? ?? 'application/octet-stream';
    final name = map['name'] as String? ?? 'status';
    final isVideo = mime.startsWith('video/') ||
        name.toLowerCase().endsWith('.mp4') ||
        name.toLowerCase().endsWith('.mkv') ||
        name.toLowerCase().endsWith('.webm');
    final modifiedMs = (map['lastModified'] as num?)?.toInt() ?? 0;
    return WhatsAppStatusItem(
      uri: map['uri'] as String? ?? '',
      name: name,
      mimeType: mime,
      sizeBytes: (map['size'] as num?)?.toInt() ?? 0,
      isVideo: isVideo,
      lastModified: modifiedMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(modifiedMs)
          : DateTime.now(),
    );
  }
}
