import 'package:flutter/material.dart';
import 'package:hammelni/models/models.dart';
import 'package:hammelni/services/services.dart';
import 'package:hammelni/theme/app_theme.dart';
import 'package:hammelni/ui/widgets/neo_widgets.dart';

class FormatPickerSheet extends StatefulWidget {
  const FormatPickerSheet({
    super.key,
    required this.url,
    required this.extractor,
    required this.downloads,
    required this.settings,
    this.onOpenInBrowser,
  });

  final String url;
  final MediaExtractorService extractor;
  final DownloadManagerService downloads;
  final SettingsService settings;
  final void Function(String url)? onOpenInBrowser;

  static Future<void> show(
    BuildContext context, {
    required String url,
    required MediaExtractorService extractor,
    required DownloadManagerService downloads,
    required SettingsService settings,
    void Function(String url)? onOpenInBrowser,
  }) {
    final pal = NeoPalette.of(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.paper,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        side: BorderSide(color: pal.border, width: 2.5),
      ),
      builder: (ctx) => FormatPickerSheet(
        url: url,
        extractor: extractor,
        downloads: downloads,
        settings: settings,
        onOpenInBrowser: onOpenInBrowser,
      ),
    );
  }

  @override
  State<FormatPickerSheet> createState() => _FormatPickerSheetState();
}

class _FormatPickerSheetState extends State<FormatPickerSheet> {
  ExtractedMedia? _media;
  String? _errorMessage;
  BrowserExtractionRequiredException? _browserException;
  bool _loading = true;
  bool _startingDownload = false;
  final Set<String> _selectedPlaylistIds = <String>{};
  String _playlistQuality = '720p';

  bool get _urlHasPlaylistParam {
    final uri = Uri.tryParse(widget.url);
    final list = uri?.queryParameters['list'];
    return list != null && list.isNotEmpty && !list.startsWith('RD');
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool forcePlaylist = false}) async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _browserException = null;
    });

    try {
      final result = forcePlaylist
          ? await widget.extractor.extractYouTubePlaylist(widget.url)
          : await widget.extractor.extract(widget.url);
      if (!mounted) return;
      setState(() {
        _media = result;
        _loading = false;
        if (result.isPlaylist) {
          _selectedPlaylistIds
            ..clear()
            ..addAll(result.playlistItems.map((e) => e.id));
        }
      });
    } on BrowserExtractionRequiredException catch (e) {
      if (!mounted) return;
      setState(() {
        _browserException = e;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _startPlaylistDownload() async {
    final media = _media;
    if (media == null || _startingDownload) return;
    final selected = media.playlistItems
        .where((item) => _selectedPlaylistIds.contains(item.id))
        .toList(growable: false);
    if (selected.isEmpty) return;

    setState(() => _startingDownload = true);
    try {
      final count = await widget.downloads.enqueuePlaylistItems(
        items: selected,
        preferredQuality: _playlistQuality,
        saveToPublic: widget.settings.settings.saveToPublicDownloads,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تمت إضافة $count فيديو لقائمة التحميل — تابع التقدم من تبويب التحميلات',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _startingDownload = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر بدء تحميل القائمة: $e')),
      );
    }
  }

  Future<void> _startDownload(MediaFormatOption option) async {
    final media = _media;
    if (media == null || _startingDownload) return;
    setState(() => _startingDownload = true);

    try {
      await widget.downloads.enqueueDownload(
        media,
        option,
        saveToPublic: widget.settings.settings.saveToPublicDownloads,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('بدأ التحميل — يمكنك متابعته من تبويب التحميلات'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _startingDownload = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذّر بدء التحميل: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.74,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: pal.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.yellow,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: pal.border, width: 2),
                    ),
                    child: const Icon(
                      Icons.arrow_downward_rounded,
                      color: AppColors.ink,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'اختر جودة التحميل',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: pal.ink,
                      ),
                    ),
                  ),
                  NeoCircleIconBtn(
                    size: 36,
                    iconSize: 18,
                    tooltip: 'إغلاق',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icons.close_rounded,
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: _buildBody(context, scrollController),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ScrollController scrollController) {
    final pal = NeoPalette.of(context);
    final colors = Theme.of(context).colorScheme;

    if (_loading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: NeoCard(
            color: pal.butter,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: pal.ink, strokeWidth: 3),
                const SizedBox(height: 18),
                Text(
                  'جاري تحليل الرابط واستخراج كل الجودات...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: pal.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: pal.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_browserException != null) {
      return Center(
        child: SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(20),
          child: NeoCard(
            color: pal.sky,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.yellow,
                    shape: BoxShape.circle,
                    border: Border.all(color: pal.border, width: 2),
                  ),
                  child: const Icon(
                    Icons.language_rounded,
                    size: 30,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'يتطلب هذا الرابط الالتقاط عبر المتصفح المدمج',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: pal.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _browserException!.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: pal.muted,
                  ),
                ),
                const SizedBox(height: 20),
                NeoButton(
                  label: 'فتح في المتصفح المدمج لالتقاط الفيديو',
                  icon: Icons.open_in_browser_rounded,
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onOpenInBrowser?.call(_browserException!.url);
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_errorMessage != null || _media == null) {
      return Center(
        child: SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(20),
          child: NeoCard(
            color: pal.blush,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    shape: BoxShape.circle,
                    border: Border.all(color: pal.border, width: 2),
                  ),
                  child: Icon(
                    Icons.error_outline_rounded,
                    size: 30,
                    color: colors.error,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'تعذّر تحليل الرابط',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: pal.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _errorMessage ??
                      'تأكد من صحة الرابط واتصالك بالإنترنت ثم حاول مجدداً.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: pal.muted,
                  ),
                ),
                const SizedBox(height: 18),
                NeoButton(
                  label: 'إعادة المحاولة',
                  icon: Icons.refresh_rounded,
                  onPressed: _load,
                ),
                if (widget.onOpenInBrowser != null) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onOpenInBrowser?.call(widget.url);
                      },
                      icon: const Icon(Icons.language_rounded),
                      label: const Text('فتح بالمتصفح'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final media = _media!;
    if (media.isPlaylist && media.playlistItems.isNotEmpty) {
      return _buildPlaylistView(context, scrollController, media);
    }

    final videoFormats =
        media.formats.where((f) => !f.isAudioOnly).toList(growable: false);
    final audioFormats =
        media.formats.where((f) => f.isAudioOnly).toList(growable: false);
    final pColor = platformColor(media.platform);

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        if (media.platform == MediaPlatform.youtube &&
            _urlHasPlaylistParam) ...[
          NeoCard(
            color: pal.sky,
            padding: const EdgeInsets.all(12),
            onTap: () => _load(forcePlaylist: true),
            child: Row(
              children: [
                const Icon(Icons.playlist_play_rounded,
                    size: 24, color: AppColors.ink),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'هذا الفيديو ضمن قائمة تشغيل — اضغط لتحميل القائمة كاملة',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: pal.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                NeoTag(
                  text: 'عرض القائمة',
                  backgroundColor: AppColors.yellow,
                  foregroundColor: AppColors.ink,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        // Media Info Header Card
        NeoCard(
          color: pal.butter,
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 112,
                height: 76,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: pal.border, width: 1.8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (media.thumbnailUrl != null &&
                          media.thumbnailUrl!.isNotEmpty)
                        Image.network(
                          media.thumbnailUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: pal.surface,
                            child: Icon(platformIcon(media.platform),
                                color: pColor, size: 32),
                          ),
                        )
                      else
                        Container(
                          color: pal.surface,
                          child: Icon(platformIcon(media.platform),
                              color: pColor, size: 32),
                        ),
                      if (media.duration != null)
                        Positioned(
                          bottom: 4,
                          left: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.ink,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              formatDuration(media.duration),
                              style: const TextStyle(
                                color: AppColors.yellow,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NeoTag(
                      text: platformArabicName(media.platform),
                      icon: platformIcon(media.platform),
                      backgroundColor: pal.surface,
                      foregroundColor: pal.ink,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      media.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: pal.ink,
                        height: 1.25,
                      ),
                    ),
                    if (media.author.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        media.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: pal.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        if (videoFormats.isNotEmpty) ...[
          _SectionLabel(
            icon: Icons.videocam_rounded,
            title: 'جودات الفيديو (MP4)',
            bg: pal.sky,
          ),
          const SizedBox(height: 10),
          ...videoFormats.map(
            (opt) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _FormatOptionTile(
                option: opt,
                busy: _startingDownload,
                onTap: () => _startDownload(opt),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (audioFormats.isNotEmpty) ...[
          _SectionLabel(
            icon: Icons.audiotrack_rounded,
            title: 'ملفات الصوت (M4A / MP3)',
            bg: pal.blush,
          ),
          const SizedBox(height: 10),
          ...audioFormats.map(
            (opt) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _FormatOptionTile(
                option: opt,
                busy: _startingDownload,
                onTap: () => _startDownload(opt),
              ),
            ),
          ),
        ],

        if (videoFormats.isEmpty && audioFormats.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Icon(Icons.info_outline_rounded, size: 36, color: pal.muted),
                const SizedBox(height: 8),
                Text(
                  'لم يتم العثور على جودات قابلة للتحميل لهذا الرابط.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700, color: pal.ink),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPlaylistView(
    BuildContext context,
    ScrollController scrollController,
    ExtractedMedia media,
  ) {
    final pal = NeoPalette.of(context);
    final items = media.playlistItems;
    final allSelected = _selectedPlaylistIds.length == items.length;
    const qualities = <(String, String)>[
      ('1080p', '1080p FHD'),
      ('720p', '720p HD'),
      ('480p', '480p'),
      ('360p', '360p'),
      ('audio', 'صوت M4A'),
    ];

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            children: [
              NeoCard(
                color: pal.butter,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        NeoTag(
                          text: 'قائمة تشغيل (${items.length} فيديو)',
                          icon: Icons.playlist_play_rounded,
                          backgroundColor: AppColors.yellow,
                          foregroundColor: AppColors.ink,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      media.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: pal.ink,
                      ),
                    ),
                    if (media.author.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        media.author,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: pal.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'جودة تحميل القائمة:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: pal.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: qualities.map((q) {
                  final selected = _playlistQuality == q.$1;
                  return GestureDetector(
                    onTap: () => setState(() => _playlistQuality = q.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.yellow : pal.surface,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: pal.border, width: 1.8),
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
                      child: Text(
                        q.$2,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: selected ? AppColors.ink : pal.ink,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'الفيديوهات (${_selectedPlaylistIds.length}/${items.length})',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: pal.ink,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        if (allSelected) {
                          _selectedPlaylistIds.clear();
                        } else {
                          _selectedPlaylistIds
                            ..clear()
                            ..addAll(items.map((e) => e.id));
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: pal.sky,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: pal.border, width: 1.5),
                      ),
                      child: Text(
                        allSelected ? 'إلغاء الكل' : 'تحديد الكل',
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
              ...items.map((item) {
                final checked = _selectedPlaylistIds.contains(item.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: NeoCard(
                    color: checked ? pal.surface : pal.paper,
                    shadowOffset: 2,
                    onTap: () {
                      setState(() {
                        if (checked) {
                          _selectedPlaylistIds.remove(item.id);
                        } else {
                          _selectedPlaylistIds.add(item.id);
                        }
                      });
                    },
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        Checkbox(
                          value: checked,
                          activeColor: AppColors.yellow,
                          checkColor: AppColors.ink,
                          onChanged: (v) {
                            setState(() {
                              if (v == true) {
                                _selectedPlaylistIds.add(item.id);
                              } else {
                                _selectedPlaylistIds.remove(item.id);
                              }
                            });
                          },
                        ),
                        Container(
                          width: 78,
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: pal.border, width: 1.5),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: item.thumbnailUrl != null &&
                                    item.thumbnailUrl!.isNotEmpty
                                ? Image.network(
                                    item.thumbnailUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      color: pal.butter,
                                      child: const Icon(
                                          Icons.play_arrow_rounded,
                                          color: AppColors.ink),
                                    ),
                                  )
                                : Container(
                                    color: pal.butter,
                                    child: const Icon(Icons.play_arrow_rounded,
                                        color: AppColors.ink),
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
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: pal.ink,
                                ),
                              ),
                              if (item.duration != null)
                                Text(
                                  formatDuration(item.duration),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: pal.muted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          decoration: BoxDecoration(
            color: pal.paper,
            border: Border(top: BorderSide(color: pal.border, width: 2)),
          ),
          child: NeoButton(
            label:
                'تحميل المحدد (${_selectedPlaylistIds.length} فيديو)',
            icon: Icons.download_rounded,
            busy: _startingDownload,
            onPressed: _selectedPlaylistIds.isEmpty || _startingDownload
                ? null
                : _startPlaylistDownload,
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.icon,
    required this.title,
    required this.bg,
  });

  final IconData icon;
  final String title;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: pal.border, width: 1.5),
          ),
          child: Icon(icon, size: 17, color: pal.ink),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w900,
            color: pal.ink,
          ),
        ),
      ],
    );
  }
}

class _FormatOptionTile extends StatelessWidget {
  const _FormatOptionTile({
    required this.option,
    required this.busy,
    required this.onTap,
  });

  final MediaFormatOption option;
  final bool busy;
  final VoidCallback onTap;

  bool get _isHd {
    final q = option.qualityLabel.toLowerCase();
    return q.contains('1080') ||
        q.contains('1440') ||
        q.contains('2160') ||
        q.contains('4k') ||
        q.contains('hd') ||
        q.contains('720');
  }

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    final badgeBg = option.isAudioOnly
        ? pal.blush
        : (_isHd ? AppColors.yellow : pal.sky);

    return NeoCard(
      shadowOffset: 3,
      onTap: busy ? null : onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 64),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: pal.border, width: 1.8),
            ),
            child: Text(
              option.qualityLabel.isNotEmpty
                  ? option.qualityLabel
                  : option.extension.toUpperCase(),
              style: TextStyle(
                color: badgeBg == AppColors.yellow ? AppColors.ink : pal.ink,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  option.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: pal.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${option.extension.toUpperCase()} • ${formatBytes(option.fileSizeBytes)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: pal.muted,
                  ),
                ),
              ],
            ),
          ),
          NeoCircleIconBtn(
            size: 36,
            iconSize: 18,
            backgroundColor: AppColors.yellow,
            foregroundColor: AppColors.ink,
            icon: Icons.arrow_downward_rounded,
            onPressed: busy ? null : onTap,
          ),
        ],
      ),
    );
  }
}
