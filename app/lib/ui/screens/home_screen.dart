import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hammelni/models/models.dart';
import 'package:hammelni/services/services.dart';
import 'package:hammelni/theme/app_theme.dart';
import 'package:hammelni/ui/screens/whatsapp_status_screen.dart';
import 'package:hammelni/ui/widgets/format_picker_sheet.dart';
import 'package:hammelni/ui/widgets/neo_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.extractor,
    required this.downloads,
    required this.settings,
    required this.clipboardUrl,
    required this.onDismissClipboard,
    required this.onOpenInBrowser,
  });

  final MediaExtractorService extractor;
  final DownloadManagerService downloads;
  final SettingsService settings;
  final String? clipboardUrl;
  final VoidCallback onDismissClipboard;
  final void Function(String url) onOpenInBrowser;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<({String name, String url, MediaPlatform platform})>
      _platforms = <({String name, String url, MediaPlatform platform})>[
    (
      name: 'يوتيوب',
      url: 'https://m.youtube.com',
      platform: MediaPlatform.youtube,
    ),
    (
      name: 'تيك توك',
      url: 'https://www.tiktok.com',
      platform: MediaPlatform.tiktok,
    ),
    (
      name: 'إنستغرام',
      url: 'https://www.instagram.com',
      platform: MediaPlatform.instagram,
    ),
    (
      name: 'فيسبوك',
      url: 'https://m.facebook.com',
      platform: MediaPlatform.facebook,
    ),
    (
      name: 'إكس',
      url: 'https://x.com',
      platform: MediaPlatform.twitter,
    ),
    (
      name: 'ريديت',
      url: 'https://www.reddit.com',
      platform: MediaPlatform.reddit,
    ),
    (
      name: 'فيميو',
      url: 'https://vimeo.com',
      platform: MediaPlatform.vimeo,
    ),
    (
      name: 'ديلي موشن',
      url: 'https://www.dailymotion.com',
      platform: MediaPlatform.dailymotion,
    ),
  ];

  final TextEditingController _inputController = TextEditingController();
  bool _searching = false;
  String? _searchError;
  List<SearchResultItem> _searchResults = const <SearchResultItem>[];

  bool get _inputIsUrl => widget.extractor.looksLikeUrl(_inputController.text);

  @override
  void initState() {
    super.initState();
    _inputController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الحافظة فارغة حالياً')),
      );
      return;
    }
    _inputController.text = text;
    _inputController.selection = TextSelection.fromPosition(
      TextPosition(offset: text.length),
    );
  }

  void _clearInput() {
    _inputController.clear();
    setState(() {
      _searchResults = const <SearchResultItem>[];
      _searchError = null;
    });
  }

  Future<void> _submitInput() async {
    final raw = _inputController.text.trim();
    if (raw.isEmpty) return;

    final extractedUrl = widget.extractor.extractUrlFromText(raw);
    if (extractedUrl != null) {
      _openFormatPicker(extractedUrl);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _searchError = null;
    });

    try {
      final results = await widget.extractor.searchYouTube(raw);
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _searching = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searchError = 'تعذّر إتمام البحث حالياً. تأكد من اتصالك بالإنترنت.';
        _searching = false;
      });
    }
  }

  void _openFormatPicker(String url) {
    FormatPickerSheet.show(
      context,
      url: url,
      extractor: widget.extractor,
      downloads: widget.downloads,
      settings: widget.settings,
      onOpenInBrowser: widget.onOpenInBrowser,
    );
  }

  void _toggleTheme() {
    final current = widget.settings.settings;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    widget.settings.updateSettings(
      current.copyWith(
        themePreference:
            isDark ? AppThemePreference.light : AppThemePreference.dark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    final tilePastels = <Color>[
      pal.butter,
      pal.sky,
      pal.blush,
      pal.mint,
      pal.surface,
      pal.butter,
      pal.sky,
      pal.blush,
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Row(
          children: [
            Image.asset(
              'assets/logo.png',
              width: 40,
              height: 40,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 10),
            Text(
              'حملها',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: pal.ink,
              ),
            ),
            const SizedBox(width: 8),
            NeoTag(
              text: 'بدون إعلانات',
              backgroundColor: pal.mint,
              foregroundColor: pal.ink,
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: NeoCircleIconBtn(
              tooltip: pal.isDark ? 'الوضع الفاتح' : 'الوضع الداكن',
              onPressed: _toggleTheme,
              backgroundColor: pal.surface,
              icon: pal.isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          // Smart Clipboard Banner
          if (widget.clipboardUrl != null) ...[
            NeoCard(
              color: pal.butter,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.content_paste_go_rounded,
                        color: AppColors.ink,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'تم اكتشاف رابط في الحافظة',
                          style: TextStyle(
                            color: pal.ink,
                            fontWeight: FontWeight.w900,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                      NeoCircleIconBtn(
                        size: 32,
                        iconSize: 16,
                        tooltip: 'تجاهل',
                        backgroundColor: pal.surface,
                        onPressed: widget.onDismissClipboard,
                        icon: Icons.close_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.clipboardUrl!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pal.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  NeoButton(
                    label: 'تحميل الآن',
                    icon: Icons.download_rounded,
                    onPressed: () {
                      final url = widget.clipboardUrl!;
                      widget.onDismissClipboard();
                      _openFormatPicker(url);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Editorial Neo-Brutalist Hero & Workbench Card (Image 1 & 3 inspired)
          NeoCard(
            color: pal.blush,
            child: Stack(
              children: [
                Positioned(
                  top: 14,
                  left: 16,
                  child: const NeoSparkle(size: 24),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Text(
                            'التحميل',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              color: pal.ink,
                              height: 1.15,
                            ),
                          ),
                          const NeoHighlightWord(
                            text: 'أسهل',
                            fontSize: 25,
                          ),
                          Text(
                            'بكتير.',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              color: pal.ink,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'الصق رابط أي فيديو أو ابحث في يوتيوب وحمّل بأعلى جودة.',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: pal.muted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _inputController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _submitInput(),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: pal.ink,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: pal.surface,
                          hintText: 'الصق رابط الفيديو أو ابحث في يوتيوب...',
                          prefixIcon: Icon(
                            _inputIsUrl
                                ? Icons.link_rounded
                                : Icons.search_rounded,
                            color: pal.ink,
                          ),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_inputController.text.isNotEmpty)
                                IconButton(
                                  tooltip: 'مسح',
                                  onPressed: _clearInput,
                                  icon: Icon(Icons.close_rounded,
                                      size: 20, color: pal.ink),
                                ),
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: GestureDetector(
                                  onTap: _pasteFromClipboard,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.yellow,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                          color: pal.border, width: 1.5),
                                    ),
                                    child: const Text(
                                      'لصق',
                                      style: TextStyle(
                                        color: AppColors.ink,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      NeoButton(
                        label: _inputIsUrl ? 'تحليل وتحميل' : 'بحث في يوتيوب',
                        icon: _inputIsUrl
                            ? Icons.arrow_downward_rounded
                            : Icons.search_rounded,
                        busy: _searching,
                        onPressed:
                            _inputController.text.trim().isEmpty || _searching
                                ? null
                                : _submitInput,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Search Error
          if (_searchError != null) ...[
            const SizedBox(height: 14),
            NeoCard(
              color: Theme.of(context).colorScheme.errorContainer,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.error_outline_rounded,
                      color: Theme.of(context).colorScheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _searchError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // YouTube Search Results
          if (_searchResults.isNotEmpty) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'نتائج البحث في يوتيوب',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: pal.ink,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(
                    () => _searchResults = const <SearchResultItem>[],
                  ),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: pal.surface,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: pal.border, width: 1.5),
                    ),
                    child: Text(
                      'إخفاء',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: pal.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ..._searchResults.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: NeoCard(
                  padding: const EdgeInsets.all(10),
                  onTap: () => _openFormatPicker(item.url),
                  child: Row(
                    children: [
                      Container(
                        width: 108,
                        height: 68,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: pal.border, width: 1.5),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2.5),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (item.thumbnailUrl != null &&
                                  item.thumbnailUrl!.isNotEmpty)
                                Image.network(
                                  item.thumbnailUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: pal.butter,
                                    child: const Icon(
                                      Icons.play_circle_rounded,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  color: pal.butter,
                                  child: const Icon(
                                    Icons.play_circle_rounded,
                                    color: AppColors.ink,
                                  ),
                                ),
                              if (item.duration != null)
                                Positioned(
                                  bottom: 4,
                                  left: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.ink,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: Text(
                                      formatDuration(item.duration),
                                      style: const TextStyle(
                                        color: AppColors.yellow,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: pal.ink,
                                height: 1.25,
                              ),
                            ),
                            if (item.author.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                item.author,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: pal.muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      NeoCircleIconBtn(
                        icon: Icons.arrow_downward_rounded,
                        backgroundColor: AppColors.yellow,
                        foregroundColor: AppColors.ink,
                        onPressed: () => _openFormatPicker(item.url),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          // Supported Platforms Grid (4x2 Pastel Neo-Brutalist Cards)
          const SizedBox(height: 22),
          Text(
            'المنصات المدعومة',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: pal.ink,
            ),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.9,
            ),
            itemCount: _platforms.length,
            itemBuilder: (context, index) {
              final p = _platforms[index];
              final color = platformColor(p.platform);
              final cardBg = tilePastels[index % tilePastels.length];
              return NeoCard(
                color: cardBg,
                shadowOffset: 3,
                onTap: () => widget.onOpenInBrowser(p.url),
                padding: const EdgeInsets.all(6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: pal.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: pal.border, width: 1.8),
                      ),
                      child: Icon(
                        platformIcon(p.platform),
                        color: pal.isDark && p.platform == MediaPlatform.tiktok
                            ? pal.ink
                            : color,
                        size: 21,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: pal.ink,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // WhatsApp Status Saver Feature Card (Image 2 style)
          const SizedBox(height: 20),
          NeoCard(
            color: pal.sky,
            padding: const EdgeInsets.all(16),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      WhatsAppStatusScreen(settings: widget.settings),
                ),
              );
            },
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: pal.border, width: 2),
                  ),
                  child: const Icon(
                    Icons.chat_rounded,
                    color: AppColors.ink,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'حالات واتساب',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: pal.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'احفظ صور وفيديوهات الحالات بجودتها الأصلية',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: pal.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                NeoCircleIconBtn(
                  icon: Icons.north_west_rounded,
                  backgroundColor: pal.surface,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            WhatsAppStatusScreen(settings: widget.settings),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
