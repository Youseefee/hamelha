import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hammelni/models/models.dart';
import 'package:hammelni/services/services.dart';
import 'package:hammelni/theme/app_theme.dart';
import 'package:hammelni/ui/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final settings = SettingsService();
  await settings.init();

  final extractor = MediaExtractorService();
  final downloads = DownloadManagerService(extractor: extractor);
  await downloads.init();

  final clipboardWatcher = ClipboardWatcher();

  runApp(
    HammelniApp(
      settings: settings,
      extractor: extractor,
      downloads: downloads,
      clipboardWatcher: clipboardWatcher,
    ),
  );
}

class HammelniApp extends StatelessWidget {
  const HammelniApp({
    super.key,
    required this.settings,
    required this.extractor,
    required this.downloads,
    required this.clipboardWatcher,
  });

  final SettingsService settings;
  final MediaExtractorService extractor;
  final DownloadManagerService downloads;
  final ClipboardWatcher clipboardWatcher;

  ThemeMode _resolveThemeMode(AppThemePreference pref) {
    switch (pref) {
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
      case AppThemePreference.system:
        return ThemeMode.system;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'حملها',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const <Locale>[Locale('ar')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _resolveThemeMode(settings.settings.themePreference),
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: AppShell(
            extractor: extractor,
            downloads: downloads,
            settings: settings,
            clipboardWatcher: clipboardWatcher,
          ),
        );
      },
    );
  }
}
