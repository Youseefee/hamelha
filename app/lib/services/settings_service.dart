import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class SettingsService extends ChangeNotifier {
  static const String _settingsKey = 'hammelni_settings_v1';
  static const String _whatsappTreeUriKey = 'hammelni_whatsapp_tree_uri_v1';

  AppSettings _settings = const AppSettings();
  String? _whatsappTreeUri;

  AppSettings get settings => _settings;
  String? get whatsappTreeUri => _whatsappTreeUri;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final rawSettings = prefs.getString(_settingsKey);
    if (rawSettings != null && rawSettings.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSettings);
        if (decoded is Map<String, dynamic>) {
          _settings = AppSettings.fromJson(decoded);
        }
      } catch (_) {}
    }
    _whatsappTreeUri = prefs.getString(_whatsappTreeUriKey);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(updated.toJson()));
  }

  Future<void> setWhatsappTreeUri(String? uri) async {
    _whatsappTreeUri = uri;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (uri == null || uri.isEmpty) {
      await prefs.remove(_whatsappTreeUriKey);
    } else {
      await prefs.setString(_whatsappTreeUriKey, uri);
    }
  }

  Future<int> clearCache() async {
    var bytesFreed = 0;
    try {
      final tempDir = await getTemporaryDirectory();
      if (!await tempDir.exists()) return 0;

      await for (final entity in tempDir.list(followLinks: false)) {
        try {
          if (entity is File) {
            bytesFreed += await entity.length();
            await entity.delete();
          } else if (entity is Directory) {
            bytesFreed += await _dirSize(entity);
            await entity.delete(recursive: true);
          }
        } catch (_) {
          // Skip files currently locked by the OS.
        }
      }
    } catch (_) {}
    return bytesFreed;
  }

  Future<int> _dirSize(Directory dir) async {
    var total = 0;
    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            total += await entity.length();
          } catch (_) {}
        }
      }
    } catch (_) {}
    return total;
  }
}
