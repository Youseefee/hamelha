import 'package:flutter/material.dart';
import 'package:hammelni/models/models.dart';
import 'package:hammelni/services/services.dart';
import 'package:hammelni/theme/app_theme.dart';
import 'package:hammelni/ui/widgets/neo_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
  });

  final SettingsService settings;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const List<(String, String)> _qualities = <(String, String)>[
    ('best', 'أعلى جودة'),
    ('1080p', '1080p'),
    ('720p', '720p'),
    ('480p', '480p'),
    ('audio', 'صوت فقط'),
  ];

  bool _clearingCache = false;

  Future<void> _clearCache() async {
    if (_clearingCache) return;
    setState(() => _clearingCache = true);
    try {
      final freedBytes = await widget.settings.clearCache();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            freedBytes > 0
                ? 'تم مسح الذاكرة المؤقتة وتحرير ${formatBytes(freedBytes)}'
                : 'الذاكرة المؤقتة فارغة بالفعل',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _clearingCache = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);

    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final s = widget.settings.settings;
        final currentQuality = _qualities.any((q) => q.$1 == s.defaultQuality)
            ? s.defaultQuality
            : '720p';

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'الإعدادات',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: pal.ink,
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Appearance Card
              NeoCard(
                color: pal.sky,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.palette_outlined, color: pal.ink),
                        const SizedBox(width: 8),
                        Text(
                          'المظهر',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: pal.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _ThemeOption(
                          label: 'فاتح',
                          icon: Icons.light_mode_rounded,
                          selected: s.themePreference == AppThemePreference.light,
                          onTap: () => widget.settings.updateSettings(
                            s.copyWith(
                              themePreference: AppThemePreference.light,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _ThemeOption(
                          label: 'داكن',
                          icon: Icons.dark_mode_rounded,
                          selected: s.themePreference == AppThemePreference.dark,
                          onTap: () => widget.settings.updateSettings(
                            s.copyWith(
                              themePreference: AppThemePreference.dark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _ThemeOption(
                          label: 'تلقائي',
                          icon: Icons.brightness_auto_rounded,
                          selected:
                              s.themePreference == AppThemePreference.system,
                          onTap: () => widget.settings.updateSettings(
                            s.copyWith(
                              themePreference: AppThemePreference.system,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Download Preferences Card
              NeoCard(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: Row(
                        children: [
                          Icon(Icons.high_quality_rounded, color: pal.ink),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'جودة التحميل الافتراضية',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: pal.ink,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppColors.yellow,
                              borderRadius: BorderRadius.circular(5),
                              border:
                                  Border.all(color: pal.border, width: 1.5),
                            ),
                            child: DropdownButton<String>(
                              value: currentQuality,
                              underline: const SizedBox.shrink(),
                              dropdownColor: pal.surface,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                color: AppColors.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                              items: _qualities
                                  .map(
                                    (q) => DropdownMenuItem<String>(
                                      value: q.$1,
                                      child: Text(
                                        q.$2,
                                        style: TextStyle(color: pal.ink),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  widget.settings.updateSettings(
                                    s.copyWith(defaultQuality: val),
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary: Icon(Icons.wifi_rounded, color: pal.ink),
                      title: Text(
                        'التحميل عبر Wi-Fi فقط',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: pal.ink,
                        ),
                      ),
                      subtitle: Text(
                        'تجنّب استهلاك باقة بيانات الهاتف أثناء التحميل',
                        style: TextStyle(fontSize: 12, color: pal.muted),
                      ),
                      value: s.wifiOnly,
                      onChanged: (val) => widget.settings.updateSettings(
                        s.copyWith(wifiOnly: val),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary:
                          Icon(Icons.content_paste_go_rounded, color: pal.ink),
                      title: Text(
                        'اكتشاف الروابط تلقائياً من الحافظة',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: pal.ink,
                        ),
                      ),
                      subtitle: Text(
                        'عرض شريط تحميل سريع عند نسخ رابط فيديو',
                        style: TextStyle(fontSize: 12, color: pal.muted),
                      ),
                      value: s.autoDetectClipboard,
                      onChanged: (val) => widget.settings.updateSettings(
                        s.copyWith(autoDetectClipboard: val),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary: Icon(Icons.folder_rounded, color: pal.ink),
                      title: Text(
                        'الحفظ في مجلد التحميلات العام (Download/7mlne)',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: pal.ink,
                        ),
                      ),
                      subtitle: Text(
                        'إظهار الملفات المحمّلة في المعرض ومدير الملفات',
                        style: TextStyle(fontSize: 12, color: pal.muted),
                      ),
                      value: s.saveToPublicDownloads,
                      onChanged: (val) => widget.settings.updateSettings(
                        s.copyWith(saveToPublicDownloads: val),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Storage / Cache Card
              NeoCard(
                color: pal.blush,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.cleaning_services_rounded, color: pal.ink),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'مسح الذاكرة المؤقتة',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: pal.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'حذف الملفات المؤقتة دون المساس بتحميلاتك المحفوظة',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: pal.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 82,
                      child: NeoButton(
                        height: 38,
                        label: 'مسح',
                        busy: _clearingCache,
                        onPressed: _clearCache,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Privacy Guarantee Card
              NeoCard(
                color: pal.butter,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.yellow,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: pal.border, width: 1.8),
                      ),
                      child: const Icon(
                        Icons.verified_user_rounded,
                        color: AppColors.ink,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'حملها — الإصدار 2.1.0 | تطبيق نظيف 100% خالٍ تماماً من الإعلانات والتتبع.',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: pal.ink,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.yellow : pal.surface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: pal.border, width: 2),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: pal.shadow,
                      offset: const Offset(2.5, 2.5),
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: selected ? AppColors.ink : pal.ink),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.ink : pal.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
