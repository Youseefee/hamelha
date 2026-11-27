enum AppThemePreference {
  light,
  dark,
  system,
}

extension AppThemePreferenceX on AppThemePreference {
  static AppThemePreference fromName(String? value) {
    if (value == null) return AppThemePreference.light;
    for (final p in AppThemePreference.values) {
      if (p.name == value) return p;
    }
    return AppThemePreference.light;
  }
}

class AppSettings {
  const AppSettings({
    this.themePreference = AppThemePreference.light,
    this.defaultQuality = '720p',
    this.wifiOnly = false,
    this.autoDetectClipboard = true,
    this.saveToPublicDownloads = true,
  });

  final AppThemePreference themePreference;
  final String defaultQuality;
  final bool wifiOnly;
  final bool autoDetectClipboard;
  final bool saveToPublicDownloads;

  AppSettings copyWith({
    AppThemePreference? themePreference,
    String? defaultQuality,
    bool? wifiOnly,
    bool? autoDetectClipboard,
    bool? saveToPublicDownloads,
  }) {
    return AppSettings(
      themePreference: themePreference ?? this.themePreference,
      defaultQuality: defaultQuality ?? this.defaultQuality,
      wifiOnly: wifiOnly ?? this.wifiOnly,
      autoDetectClipboard: autoDetectClipboard ?? this.autoDetectClipboard,
      saveToPublicDownloads:
          saveToPublicDownloads ?? this.saveToPublicDownloads,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'themePreference': themePreference.name,
      'defaultQuality': defaultQuality,
      'wifiOnly': wifiOnly,
      'autoDetectClipboard': autoDetectClipboard,
      'saveToPublicDownloads': saveToPublicDownloads,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      themePreference:
          AppThemePreferenceX.fromName(json['themePreference'] as String?),
      defaultQuality: json['defaultQuality'] as String? ?? '720p',
      wifiOnly: json['wifiOnly'] as bool? ?? false,
      autoDetectClipboard: json['autoDetectClipboard'] as bool? ?? true,
      saveToPublicDownloads: json['saveToPublicDownloads'] as bool? ?? true,
    );
  }
}
