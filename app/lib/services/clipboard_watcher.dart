import 'package:flutter/services.dart';

import 'media_extractor_service.dart';

class ClipboardWatcher {
  ClipboardWatcher({Future<String?> Function()? readClipboard})
      : _readClipboard = readClipboard ?? _defaultReadClipboard;

  final Future<String?> Function() _readClipboard;
  String? _lastHandledUrl;

  static Future<String?> _defaultReadClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      return data?.text;
    } catch (_) {
      return null;
    }
  }

  Future<String?> checkNewSupportedUrl(MediaExtractorService extractor) async {
    final text = await _readClipboard();
    if (text == null || text.trim().isEmpty) return null;

    final url = extractor.extractUrlFromText(text);
    if (url == null || url == _lastHandledUrl) return null;

    return url;
  }

  void markHandled(String url) {
    _lastHandledUrl = url.trim();
  }
}
