import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:hammelni/services/services.dart';
import 'package:hammelni/theme/app_theme.dart';
import 'package:hammelni/ui/widgets/format_picker_sheet.dart';
import 'package:hammelni/ui/widgets/neo_widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

class BrowserScreen extends StatefulWidget {
  const BrowserScreen({
    super.key,
    required this.extractor,
    required this.downloads,
    required this.settings,
    required this.requestedUrl,
  });

  final MediaExtractorService extractor;
  final DownloadManagerService downloads;
  final SettingsService settings;
  final ValueNotifier<String?> requestedUrl;

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  static const List<({String label, String url})> _bookmarks =
      <({String label, String url})>[
    (label: 'يوتيوب', url: 'https://m.youtube.com'),
    (label: 'تيك توك', url: 'https://www.tiktok.com'),
    (label: 'إنستغرام', url: 'https://www.instagram.com'),
    (label: 'فيسبوك', url: 'https://m.facebook.com'),
    (label: 'إكس', url: 'https://x.com'),
    (label: 'فيميو', url: 'https://vimeo.com'),
  ];

  static const String _hookJs = '''
(function() {
  if (window.__hammelniHooked) return;
  window.__hammelniHooked = true;
  window.__hammelniVideos = [];
  function record(u) {
    if (!u || typeof u !== 'string') return;
    if (u.startsWith('http') && !u.startsWith('blob:') &&
        (u.indexOf('.mp4') !== -1 || u.indexOf('cdninstagram.com') !== -1 || u.indexOf('fbcdn.net') !== -1 || u.indexOf('video_url') !== -1)) {
      if (u.indexOf('.jpg') === -1 && u.indexOf('.png') === -1 && u.indexOf('.webp') === -1 && u.indexOf('.css') === -1 && u.indexOf('.js') === -1) {
        if (window.__hammelniVideos.indexOf(u) === -1) window.__hammelniVideos.push(u);
      }
    }
  }
  var origFetch = window.fetch;
  if (origFetch) {
    window.fetch = function() {
      try { record(typeof arguments[0] === 'string' ? arguments[0] : (arguments[0] && arguments[0].url)); } catch(_) {}
      return origFetch.apply(this, arguments).then(function(res) {
        try {
          var ct = res.headers && res.headers.get ? (res.headers.get('content-type') || '') : '';
          if (ct.indexOf('video/') === 0) record(res.url);
        } catch(_) {}
        return res;
      });
    };
  }
  var origOpen = XMLHttpRequest.prototype.open;
  XMLHttpRequest.prototype.open = function(m, u) {
    try { record(u); } catch(_) {}
    return origOpen.apply(this, arguments);
  };
})();
''';

  static const String _snifferJs = '''
(function() {
  try {
    var urls = (window.__hammelniVideos || []).slice();
    document.querySelectorAll('video, source').forEach(function(el) {
      var src = el.currentSrc || el.src || el.getAttribute('src');
      if (src && src.startsWith('http') && !src.startsWith('blob:')) {
        if (urls.indexOf(src) === -1) urls.push(src);
      }
    });
    if (window.performance && performance.getEntriesByType) {
      performance.getEntriesByType('resource').forEach(function(e) {
        if (e.name && e.name.startsWith('http') && e.name.indexOf('.mp4') !== -1) {
          if (urls.indexOf(e.name) === -1) urls.push(e.name);
        }
      });
    }
    var html = document.body ? document.body.innerHTML : '';
    var matches = html.match(/https?:\\\\\\/\\\\\\/[^"'<>\\s]+\\.mp4[^"'<>\\s]*/g) || [];
    for (var i = 0; i < matches.length && urls.length < 8; i++) {
      var clean = matches[i].replace(/\\\\\\//g, '/').replace(/\\\\u0026/g, '&').replace(/&amp;/g, '&');
      if (urls.indexOf(clean) === -1) urls.push(clean);
    }
    return JSON.stringify(urls);
  } catch (e) {
    return '[]';
  }
})();
''';

  late final WebViewController _controller;
  final TextEditingController _urlController =
      TextEditingController(text: 'https://m.youtube.com');

  String _currentUrl = 'https://m.youtube.com';
  String _pageTitle = '';
  int _progress = 0;
  bool _canGoBack = false;
  bool _canGoForward = false;
  List<String> _sniffedUrls = const <String>[];

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageStarted: (url) {
            if (!mounted) return;
            setState(() {
              _currentUrl = url;
              _urlController.text = url;
              _sniffedUrls = const <String>[];
            });
            _updateNavState();
          },
          onPageFinished: (url) async {
            if (!mounted) return;
            final title = await _controller.getTitle() ?? '';
            if (!mounted) return;
            setState(() {
              _currentUrl = url;
              _urlController.text = url;
              _pageTitle = title;
            });
            _updateNavState();
            try {
              await _controller.runJavaScript(_hookJs);
            } catch (_) {}
            await _sniffPageVideos();
          },
        ),
      )
      ..loadRequest(Uri.parse(_currentUrl));

    widget.requestedUrl.addListener(_onRequestedUrl);
    if (widget.requestedUrl.value != null) {
      _onRequestedUrl();
    }
  }

  void _onRequestedUrl() {
    final target = widget.requestedUrl.value;
    if (target == null || target.isEmpty) return;
    widget.requestedUrl.value = null;
    _loadUrl(target);
  }

  Future<void> _updateNavState() async {
    final back = await _controller.canGoBack();
    final forward = await _controller.canGoForward();
    if (!mounted) return;
    setState(() {
      _canGoBack = back;
      _canGoForward = forward;
    });
  }

  Future<void> _sniffPageVideos() async {
    try {
      final raw = await _controller.runJavaScriptReturningResult(_snifferJs);
      String jsonStr = raw.toString();
      if (jsonStr.startsWith('"') && jsonStr.endsWith('"')) {
        jsonStr = jsonDecode(jsonStr) as String;
      }
      final decoded = jsonDecode(jsonStr);
      if (decoded is List) {
        final found = decoded
            .map((e) => e.toString())
            .where((u) => u.startsWith('http'))
            .toList(growable: false);
        if (mounted) {
          setState(() => _sniffedUrls = found);
        }
      }
    } catch (_) {
      // Ignore JS errors on restricted pages.
    }
  }

  void _loadUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    String target = trimmed;
    if (!target.startsWith('http://') && !target.startsWith('https://')) {
      if (target.contains('.') && !target.contains(' ')) {
        target = 'https://$target';
      } else {
        target =
            'https://m.youtube.com/results?search_query=${Uri.encodeQueryComponent(target)}';
      }
    }
    _urlController.text = target;
    _controller.loadRequest(Uri.parse(target));
  }

  bool get _isDownloadablePage {
    if (_sniffedUrls.isNotEmpty) return true;
    final lower = _currentUrl.toLowerCase();
    return lower.contains('youtube.com/watch') ||
        lower.contains('youtube.com/shorts/') ||
        lower.contains('youtu.be/') ||
        lower.contains('tiktok.com/') && lower.contains('/video/') ||
        lower.contains('instagram.com/reel/') ||
        lower.contains('instagram.com/p/') ||
        lower.contains('facebook.com/watch') ||
        lower.contains('facebook.com/reel') ||
        lower.contains('/videos/') ||
        lower.contains('fb.watch') ||
        lower.contains('x.com/') && lower.contains('/status/') ||
        lower.contains('twitter.com/') && lower.contains('/status/') ||
        lower.contains('vimeo.com/') ||
        lower.contains('dailymotion.com/video/') ||
        lower.contains('reddit.com/r/');
  }

  Future<void> _handleDownloadFab() async {
    await _sniffPageVideos();
    if (!mounted) return;

    final pal = NeoPalette.of(context);
    if (_sniffedUrls.isNotEmpty) {
      final directUrl = _sniffedUrls.first;
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: pal.paper,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          side: BorderSide(color: pal.border, width: 2.5),
        ),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'تم اكتشاف فيديو في الصفحة',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: pal.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _pageTitle.isNotEmpty ? _pageTitle : _currentUrl,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: pal.muted,
                  ),
                ),
                const SizedBox(height: 16),
                NeoButton(
                  label: 'اختيار الجودة من رابط الصفحة',
                  icon: Icons.high_quality_rounded,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    FormatPickerSheet.show(
                      context,
                      url: _currentUrl,
                      extractor: widget.extractor,
                      downloads: widget.downloads,
                      settings: widget.settings,
                    );
                  },
                ),
                const SizedBox(height: 10),
                NeoButton(
                  label: 'تحميل البث المباشر الملتقط فوراً',
                  icon: Icons.bolt_rounded,
                  backgroundColor: AppColors.yellow,
                  foregroundColor: AppColors.ink,
                  shadowColor: pal.shadow,
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await widget.downloads.enqueueDirectUrl(
                      url: directUrl,
                      title: _pageTitle.isNotEmpty ? _pageTitle : 'فيديو_مباشر',
                      saveToPublic:
                          widget.settings.settings.saveToPublicDownloads,
                    );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'بدأ التحميل — يمكنك متابعته من تبويب التحميلات',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    FormatPickerSheet.show(
      context,
      url: _currentUrl,
      extractor: widget.extractor,
      downloads: widget.downloads,
      settings: widget.settings,
    );
  }

  @override
  void dispose() {
    widget.requestedUrl.removeListener(_onRequestedUrl);
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Browser Toolbar
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
              child: Row(
                children: [
                  NeoCircleIconBtn(
                    size: 36,
                    iconSize: 18,
                    tooltip: 'رجوع',
                    onPressed:
                        _canGoBack ? () => _controller.goBack() : null,
                    icon: Icons.arrow_back_rounded,
                  ),
                  const SizedBox(width: 6),
                  NeoCircleIconBtn(
                    size: 36,
                    iconSize: 18,
                    tooltip: 'تقدم',
                    onPressed:
                        _canGoForward ? () => _controller.goForward() : null,
                    icon: Icons.arrow_forward_rounded,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _urlController,
                      textDirection: TextDirection.ltr,
                      textInputAction: TextInputAction.go,
                      onSubmitted: _loadUrl,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: pal.ink,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'أدخل رابطاً أو ابحث...',
                        isDense: true,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  NeoCircleIconBtn(
                    size: 36,
                    iconSize: 18,
                    tooltip: 'تحديث',
                    backgroundColor: AppColors.yellow,
                    foregroundColor: AppColors.ink,
                    onPressed: () => _controller.reload(),
                    icon: Icons.refresh_rounded,
                  ),
                ],
              ),
            ),

            // Quick Bookmark Chips
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: _bookmarks.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final b = _bookmarks[index];
                  final active = _currentUrl
                      .toLowerCase()
                      .contains(Uri.parse(b.url).host.replaceFirst('www.', '').replaceFirst('m.', ''));
                  return GestureDetector(
                    onTap: () => _loadUrl(b.url),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: active ? AppColors.yellow : pal.surface,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: pal.border, width: 1.8),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: pal.shadow,
                            offset: const Offset(2, 2),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Text(
                        b.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: active ? AppColors.ink : pal.ink,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // Loading Progress Bar
            if (_progress > 0 && _progress < 100)
              LinearProgressIndicator(
                value: _progress / 100.0,
                minHeight: 4,
                color: AppColors.yellow,
                backgroundColor: pal.border,
              )
            else
              const Divider(height: 2),

            // WebView
            Expanded(
              child: WebViewWidget(controller: _controller),
            ),
          ],
        ),
      ),
      floatingActionButton: _isDownloadablePage
          ? SizedBox(
              width: 175,
              child: NeoButton(
                label: 'تحميل الفيديو',
                icon: Icons.arrow_downward_rounded,
                backgroundColor: AppColors.yellow,
                foregroundColor: AppColors.ink,
                shadowColor: AppColors.ink,
                onPressed: _handleDownloadFab,
              ),
            )
          : null,
    );
  }
}
