import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hammelni/services/services.dart';
import 'package:hammelni/theme/app_theme.dart';
import 'package:hammelni/ui/screens/browser_screen.dart';
import 'package:hammelni/ui/screens/downloads_screen.dart';
import 'package:hammelni/ui/screens/home_screen.dart';
import 'package:hammelni/ui/screens/settings_screen.dart';
import 'package:hammelni/ui/widgets/format_picker_sheet.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.extractor,
    required this.downloads,
    required this.settings,
    required this.clipboardWatcher,
  });

  final MediaExtractorService extractor;
  final DownloadManagerService downloads;
  final SettingsService settings;
  final ClipboardWatcher clipboardWatcher;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  String? _clipboardUrl;
  final ValueNotifier<String?> _browserRequestedUrl =
      ValueNotifier<String?>(null);
  StreamSubscription<String>? _shareSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initSharedIntents();
    _checkClipboard();
  }

  Future<void> _initSharedIntents() async {
    final initial = await AndroidBridge.getInitialSharedText();
    if (initial != null && initial.isNotEmpty) {
      _handleSharedText(initial);
    }
    _shareSub = AndroidBridge.sharedTextStream.listen(_handleSharedText);
  }

  void _handleSharedText(String rawText) {
    final url = widget.extractor.extractUrlFromText(rawText);
    if (url == null || !mounted) return;
    widget.clipboardWatcher.markHandled(url);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FormatPickerSheet.show(
        context,
        url: url,
        extractor: widget.extractor,
        downloads: widget.downloads,
        settings: widget.settings,
        onOpenInBrowser: _openInBrowser,
      );
    });
  }

  Future<void> _checkClipboard() async {
    if (!widget.settings.settings.autoDetectClipboard) return;
    final found =
        await widget.clipboardWatcher.checkNewSupportedUrl(widget.extractor);
    if (!mounted) return;
    if (found != null) {
      setState(() => _clipboardUrl = found);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClipboard();
    }
  }

  void _openInBrowser(String url) {
    setState(() => _currentIndex = 1);
    _browserRequestedUrl.value = url;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shareSub?.cancel();
    _browserRequestedUrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            extractor: widget.extractor,
            downloads: widget.downloads,
            settings: widget.settings,
            clipboardUrl: _clipboardUrl,
            onDismissClipboard: () => setState(() => _clipboardUrl = null),
            onOpenInBrowser: _openInBrowser,
          ),
          BrowserScreen(
            extractor: widget.extractor,
            downloads: widget.downloads,
            settings: widget.settings,
            requestedUrl: _browserRequestedUrl,
          ),
          DownloadsScreen(
            downloads: widget.downloads,
            onGoHome: () => setState(() => _currentIndex = 0),
          ),
          SettingsScreen(settings: widget.settings),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: widget.downloads,
        builder: (context, _) {
          final activeCount = widget.downloads.activeCount;
          return Container(
            decoration: BoxDecoration(
              color: pal.surface,
              border: Border(
                top: BorderSide(color: pal.border, width: 2),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    _NeoNavItem(
                      label: 'الرئيسية',
                      icon: Icons.home_outlined,
                      selectedIcon: Icons.home_rounded,
                      selected: _currentIndex == 0,
                      onTap: () => setState(() => _currentIndex = 0),
                    ),
                    _NeoNavItem(
                      label: 'المتصفح',
                      icon: Icons.public_outlined,
                      selectedIcon: Icons.public_rounded,
                      selected: _currentIndex == 1,
                      onTap: () => setState(() => _currentIndex = 1),
                    ),
                    _NeoNavItem(
                      label: 'التحميلات',
                      icon: Icons.download_outlined,
                      selectedIcon: Icons.download_rounded,
                      selected: _currentIndex == 2,
                      badgeCount: activeCount,
                      onTap: () => setState(() => _currentIndex = 2),
                    ),
                    _NeoNavItem(
                      label: 'الإعدادات',
                      icon: Icons.tune_outlined,
                      selectedIcon: Icons.tune_rounded,
                      selected: _currentIndex == 3,
                      onTap: () => setState(() => _currentIndex = 3),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NeoNavItem extends StatelessWidget {
  const _NeoNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    final fg = selected ? AppColors.ink : pal.muted;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? AppColors.yellow : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: selected
                ? Border.all(color: pal.border, width: 2)
                : Border.all(color: Colors.transparent, width: 2),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: pal.shadow,
                      offset: const Offset(2, 2),
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    selected ? selectedIcon : icon,
                    size: 22,
                    color: fg,
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      top: -5,
                      left: -9,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppColors.ink, width: 1.5),
                        ),
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
