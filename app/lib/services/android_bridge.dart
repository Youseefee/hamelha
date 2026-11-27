import 'package:flutter/services.dart';

import '../models/models.dart';

/// Native Android bridge for share intents, MediaStore downloads, and SAF.
class AndroidBridge {
  AndroidBridge._();

  static const MethodChannel _channel = MethodChannel('com.hammelni.app/native');
  static const EventChannel _shareEventChannel =
      EventChannel('com.hammelni.app/share_events');

  static Stream<String>? _cachedShareStream;

  static Future<String?> getInitialSharedText() async {
    try {
      final result = await _channel.invokeMethod<String>('getInitialSharedText');
      final trimmed = result?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Stream<String> get sharedTextStream {
    _cachedShareStream ??= _shareEventChannel
        .receiveBroadcastStream()
        .where((event) => event is String && event.trim().isNotEmpty)
        .map((event) => (event as String).trim())
        .handleError((_) {});
    return _cachedShareStream!;
  }

  static Future<String?> saveToPublicDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
  }) async {
    try {
      return await _channel.invokeMethod<String>(
        'saveToPublicDownloads',
        <String, dynamic>{
          'sourcePath': sourcePath,
          'fileName': fileName,
          'mimeType': mimeType,
        },
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<String?> pickDirectory() async {
    try {
      return await _channel.invokeMethod<String>('pickDirectory');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<List<WhatsAppStatusItem>> listDirectoryMedia(
    String treeUri,
  ) async {
    try {
      final raw = await _channel.invokeMethod<List<Object?>>(
        'listDirectoryMedia',
        <String, dynamic>{'treeUri': treeUri},
      );
      if (raw == null) return const <WhatsAppStatusItem>[];
      return raw
          .whereType<Map<Object?, Object?>>()
          .map(WhatsAppStatusItem.fromMap)
          .toList(growable: false);
    } on MissingPluginException {
      return const <WhatsAppStatusItem>[];
    } on PlatformException {
      return const <WhatsAppStatusItem>[];
    }
  }

  static Future<String?> copySafUriToDownloads({
    required String uriString,
    required String fileName,
    required String mimeType,
  }) async {
    try {
      return await _channel.invokeMethod<String>(
        'copySafUriToDownloads',
        <String, dynamic>{
          'uriString': uriString,
          'fileName': fileName,
          'mimeType': mimeType,
        },
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<bool> muxMp4({
    required String videoPath,
    required String audioPath,
    required String outputPath,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'muxMp4',
        <String, dynamic>{
          'videoPath': videoPath,
          'audioPath': audioPath,
          'outputPath': outputPath,
        },
      );
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
