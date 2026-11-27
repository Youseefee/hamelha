import 'package:flutter/material.dart';
import 'package:hammelni/models/models.dart';

class AppColors {
  AppColors._();

  // Neo-Brutalist Core Ink & Paper
  static const Color paper = Color(0xFFFAF8F5);
  static const Color white = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF0A0A0A);
  static const Color inkMuted = Color(0xFF525252);

  // Neo-Brutalist Brand & Pastel Blocks
  static const Color yellow = Color(0xFFF4E917);
  static const Color butter = Color(0xFFFFF8C9);
  static const Color sky = Color(0xFFCEEEFF);
  static const Color blush = Color(0xFFFFE0E6);
  static const Color mint = Color(0xFFD3F9E5);
  static const Color lavender = Color(0xFFEAE2FF);
  static const Color peach = Color(0xFFFFE6CC);

  // Semantic Accents
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldBright = Color(0xFF10B981);
  static const Color oceanBlue = Color(0xFF0284C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEE2E2);

  // Dark Neo-Brutalist Surfaces (Pure Pitch-Black AMOLED)
  static const Color darkPaper = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF060608);
  static const Color darkSurfaceAlt = Color(0xFF0E0E12);
  static const Color darkBorder = Color(0xFF383842);
  static const Color darkText = Color(0xFFFAF8F5);
  static const Color darkTextMuted = Color(0xFFA1A1AA);
}

class NeoPalette {
  const NeoPalette({
    required this.isDark,
    required this.paper,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.border,
    required this.shadow,
    required this.yellow,
    required this.butter,
    required this.sky,
    required this.blush,
    required this.mint,
    required this.primaryActionBg,
    required this.primaryActionFg,
  });

  final bool isDark;
  final Color paper;
  final Color surface;
  final Color ink;
  final Color muted;
  final Color border;
  final Color shadow;
  final Color yellow;
  final Color butter;
  final Color sky;
  final Color blush;
  final Color mint;
  final Color primaryActionBg;
  final Color primaryActionFg;

  static NeoPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const NeoPalette(
        isDark: true,
        paper: AppColors.darkPaper,
        surface: AppColors.darkSurface,
        ink: AppColors.darkText,
        muted: AppColors.darkTextMuted,
        border: Color(0xFF383842),
        shadow: Color(0xFF18181D),
        yellow: AppColors.yellow,
        butter: Color(0xFF121002),
        sky: Color(0xFF040E14),
        blush: Color(0xFF15060A),
        mint: Color(0xFF04120B),
        primaryActionBg: AppColors.yellow,
        primaryActionFg: AppColors.ink,
      );
    }
    return const NeoPalette(
      isDark: false,
      paper: AppColors.paper,
      surface: AppColors.white,
      ink: AppColors.ink,
      muted: AppColors.inkMuted,
      border: AppColors.ink,
      shadow: AppColors.ink,
      yellow: AppColors.yellow,
      butter: AppColors.butter,
      sky: AppColors.sky,
      blush: AppColors.blush,
      mint: AppColors.mint,
      primaryActionBg: AppColors.ink,
      primaryActionFg: AppColors.white,
    );
  }
}

class AppTheme {
  AppTheme._();

  static const String fontFamily = 'Cairo';
  static const List<String> fontFallback = <String>['CairoLatin'];

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    TextStyle base(double size, FontWeight weight, Color color, {double? height}) {
      return TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      );
    }

    return TextTheme(
      headlineLarge: base(28, FontWeight.w900, primary, height: 1.15),
      headlineMedium: base(22, FontWeight.w900, primary, height: 1.2),
      titleLarge: base(18, FontWeight.w800, primary, height: 1.25),
      titleMedium: base(16, FontWeight.w800, primary, height: 1.3),
      bodyLarge: base(15, FontWeight.w600, primary, height: 1.45),
      bodyMedium: base(14, FontWeight.w600, primary, height: 1.45),
      bodySmall: base(12.5, FontWeight.w600, secondary, height: 1.4),
      labelLarge: base(14, FontWeight.w800, primary),
      labelMedium: base(12.5, FontWeight.w700, secondary),
      labelSmall: base(11.5, FontWeight.w700, secondary),
    );
  }

  static ThemeData light() {
    final colorScheme = const ColorScheme.light(
      primary: AppColors.ink,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.yellow,
      onPrimaryContainer: AppColors.ink,
      secondary: AppColors.oceanBlue,
      onSecondary: AppColors.white,
      secondaryContainer: AppColors.sky,
      onSecondaryContainer: AppColors.ink,
      tertiary: AppColors.emerald,
      onTertiary: AppColors.white,
      tertiaryContainer: AppColors.mint,
      onTertiaryContainer: AppColors.ink,
      error: AppColors.danger,
      onError: AppColors.white,
      errorContainer: AppColors.dangerSoft,
      onErrorContainer: AppColors.danger,
      surface: AppColors.white,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkMuted,
      outline: AppColors.ink,
      outlineVariant: Color(0xFFD6D3CD),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.paper,
      textTheme: _buildTextTheme(AppColors.ink, AppColors.inkMuted),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFallback,
          color: AppColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.ink, width: 2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        hintStyle: const TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFallback,
          color: AppColors.inkMuted,
          fontWeight: FontWeight.w600,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppColors.ink, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppColors.ink, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppColors.ink, width: 2.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: AppColors.white,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: const BorderSide(color: AppColors.ink, width: 2),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFallback,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.ink, width: 2),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFallback,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFallback,
          color: AppColors.yellow,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.yellow, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.ink,
        thickness: 1.5,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.ink, width: 2.5),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = const ColorScheme.dark(
      primary: AppColors.yellow,
      onPrimary: AppColors.ink,
      primaryContainer: Color(0xFF2C2914),
      onPrimaryContainer: AppColors.yellow,
      secondary: Color(0xFF7DD3FC),
      onSecondary: AppColors.ink,
      secondaryContainer: Color(0xFF142733),
      onSecondaryContainer: Color(0xFFCEEEFF),
      tertiary: AppColors.emeraldBright,
      onTertiary: AppColors.ink,
      tertiaryContainer: Color(0xFF122B21),
      onTertiaryContainer: AppColors.mint,
      error: Color(0xFFFCA5A5),
      onError: AppColors.ink,
      errorContainer: Color(0xFF3F1515),
      onErrorContainer: Color(0xFFFEE2E2),
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkText,
      onSurfaceVariant: AppColors.darkTextMuted,
      outline: Color(0xFF383842),
      outlineVariant: Color(0xFF222228),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkPaper,
      textTheme: _buildTextTheme(AppColors.darkText, AppColors.darkTextMuted),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkPaper,
        foregroundColor: AppColors.darkText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFallback,
          color: AppColors.darkText,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: Color(0xFF383842), width: 2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurfaceAlt,
        hintStyle: const TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFallback,
          color: AppColors.darkTextMuted,
          fontWeight: FontWeight.w600,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Color(0xFF383842), width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Color(0xFF383842), width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppColors.yellow, width: 2.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.yellow,
          foregroundColor: AppColors.ink,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: const BorderSide(color: AppColors.yellow, width: 2),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFallback,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.darkSurface,
          foregroundColor: AppColors.darkText,
          side: const BorderSide(color: Color(0xFFE5E2DC), width: 2),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFallback,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.yellow,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFallback,
          color: AppColors.ink,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.ink, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF3A3A44),
        thickness: 1.5,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: Color(0xFFE5E2DC), width: 2.5),
        ),
      ),
    );
  }
}

String formatBytes(int? bytes) {
  if (bytes == null || bytes <= 0) return 'حجم غير معروف';
  const units = <String>['بايت', 'ك.ب', 'م.ب', 'ج.ب'];
  double size = bytes.toDouble();
  int unitIndex = 0;
  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex++;
  }
  final formatted =
      size >= 100 || unitIndex == 0 ? size.toStringAsFixed(0) : size.toStringAsFixed(1);
  return '$formatted ${units[unitIndex]}';
}

String formatSpeed(double bytesPerSec) {
  if (bytesPerSec <= 0) return '';
  return '${formatBytes(bytesPerSec.round())}/ث';
}

String formatDuration(Duration? duration) {
  if (duration == null) return '';
  final totalSeconds = duration.inSeconds;
  if (totalSeconds < 0) return '00:00';
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${two(minutes)}:${two(seconds)}';
  }
  return '${two(minutes)}:${two(seconds)}';
}

String platformArabicName(MediaPlatform platform) => platform.displayNameAr;

Color platformColor(MediaPlatform platform) {
  switch (platform) {
    case MediaPlatform.youtube:
      return const Color(0xFFDC2626);
    case MediaPlatform.tiktok:
      return const Color(0xFF0A0A0A);
    case MediaPlatform.instagram:
      return const Color(0xFFE11D48);
    case MediaPlatform.facebook:
      return const Color(0xFF1D4ED8);
    case MediaPlatform.twitter:
      return const Color(0xFF0284C7);
    case MediaPlatform.reddit:
      return const Color(0xFFEA580C);
    case MediaPlatform.vimeo:
      return const Color(0xFF0EA5E9);
    case MediaPlatform.dailymotion:
      return const Color(0xFF2563EB);
    case MediaPlatform.pinterest:
      return const Color(0xFFB91C1C);
    case MediaPlatform.soundcloud:
      return const Color(0xFFF97316);
    case MediaPlatform.direct:
      return AppColors.emerald;
    case MediaPlatform.web:
      return AppColors.oceanBlue;
  }
}

IconData platformIcon(MediaPlatform platform) {
  switch (platform) {
    case MediaPlatform.youtube:
      return Icons.play_circle_filled_rounded;
    case MediaPlatform.tiktok:
      return Icons.music_note_rounded;
    case MediaPlatform.instagram:
      return Icons.camera_alt_rounded;
    case MediaPlatform.facebook:
      return Icons.facebook_rounded;
    case MediaPlatform.twitter:
      return Icons.alternate_email_rounded;
    case MediaPlatform.reddit:
      return Icons.forum_rounded;
    case MediaPlatform.vimeo:
      return Icons.ondemand_video_rounded;
    case MediaPlatform.dailymotion:
      return Icons.video_library_rounded;
    case MediaPlatform.pinterest:
      return Icons.push_pin_rounded;
    case MediaPlatform.soundcloud:
      return Icons.graphic_eq_rounded;
    case MediaPlatform.direct:
      return Icons.link_rounded;
    case MediaPlatform.web:
      return Icons.public_rounded;
  }
}
