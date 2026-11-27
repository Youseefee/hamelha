import 'package:flutter/material.dart';
import 'package:hammelni/models/models.dart';
import 'package:hammelni/services/services.dart';
import 'package:hammelni/theme/app_theme.dart';
import 'package:hammelni/ui/widgets/neo_widgets.dart';

class WhatsAppStatusScreen extends StatefulWidget {
  const WhatsAppStatusScreen({
    super.key,
    required this.settings,
  });

  final SettingsService settings;

  @override
  State<WhatsAppStatusScreen> createState() => _WhatsAppStatusScreenState();
}

class _WhatsAppStatusScreenState extends State<WhatsAppStatusScreen> {
  List<WhatsAppStatusItem> _items = const <WhatsAppStatusItem>[];
  bool _loading = false;
  final Set<String> _savingUris = <String>{};
  final Set<String> _savedUris = <String>{};

  @override
  void initState() {
    super.initState();
    if (widget.settings.whatsappTreeUri != null &&
        widget.settings.whatsappTreeUri!.isNotEmpty) {
      _loadStatuses(widget.settings.whatsappTreeUri!);
    }
  }

  Future<void> _pickFolder() async {
    final uri = await AndroidBridge.pickDirectory();
    if (uri == null || uri.isEmpty) return;
    await widget.settings.setWhatsappTreeUri(uri);
    await _loadStatuses(uri);
  }

  Future<void> _loadStatuses(String treeUri) async {
    setState(() => _loading = true);
    try {
      final list = await AndroidBridge.listDirectoryMedia(treeUri);
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر قراءة الحالات: $e')),
      );
    }
  }

  Future<void> _saveStatus(WhatsAppStatusItem item) async {
    if (_savingUris.contains(item.uri)) return;
    setState(() => _savingUris.add(item.uri));

    try {
      final savedPath = await AndroidBridge.copySafUriToDownloads(
        uriString: item.uri,
        fileName: item.name,
        mimeType: item.mimeType,
      );
      if (!mounted) return;
      setState(() {
        _savingUris.remove(item.uri);
        if (savedPath != null) {
          _savedUris.add(item.uri);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? 'تم حفظ الحالة في Download/7mlne'
                : 'تعذّر حفظ الحالة',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingUris.remove(item.uri));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء الحفظ: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    final treeUri = widget.settings.whatsappTreeUri;
    final hasFolder = treeUri != null && treeUri.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'حالات واتساب',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w900,
            color: pal.ink,
          ),
        ),
        actions: [
          if (hasFolder)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: NeoCircleIconBtn(
                size: 36,
                iconSize: 18,
                tooltip: 'تحديث',
                onPressed: _loading ? null : () => _loadStatuses(treeUri),
                icon: Icons.refresh_rounded,
              ),
            ),
          if (hasFolder)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: NeoCircleIconBtn(
                size: 36,
                iconSize: 18,
                tooltip: 'تغيير المجلد',
                backgroundColor: AppColors.yellow,
                foregroundColor: AppColors.ink,
                onPressed: _pickFolder,
                icon: Icons.folder_open_rounded,
              ),
            ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: pal.ink))
          : !hasFolder
              ? _buildOnboarding(context)
              : _items.isEmpty
                  ? _buildEmptyStatuses(context, treeUri)
                  : _buildGrid(context),
    );
  }

  /// Directly inspired by the numbered 01 / 02 / 03 pastel cards in Image 2.
  Widget _buildOnboarding(BuildContext context) {
    final pal = NeoPalette.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'احفظ حالات واتساب بجودتها الأصلية في 3 خطوات:',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w900,
            color: pal.ink,
          ),
        ),
        const SizedBox(height: 14),
        _NumberedStepCard(
          number: '01',
          color: pal.butter,
          icon: Icons.visibility_rounded,
          title: 'شاهد الحالة أولاً',
          body: 'افتح تطبيق واتساب وشاهد الحالة التي تريد حفظها لتُخزّن على جهازك.',
        ),
        const SizedBox(height: 12),
        _NumberedStepCard(
          number: '02',
          color: pal.sky,
          icon: Icons.folder_special_rounded,
          title: 'اختر مجلد .Statuses',
          body:
              'اضغط الزر بالأسفل واختر Android/media/com.whatsapp/WhatsApp/Media/.Statuses.',
        ),
        const SizedBox(height: 12),
        _NumberedStepCard(
          number: '03',
          color: pal.blush,
          icon: Icons.download_done_rounded,
          title: 'احفظ بضغطة واحدة',
          body:
              'اضغط «استخدام هذا المجلد» وستظهر كل الصور والفيديوهات للحفظ المباشر في Download/7mlne.',
        ),
        const SizedBox(height: 20),
        NeoButton(
          label: 'اختيار مجلد حالات واتساب',
          icon: Icons.folder_special_rounded,
          onPressed: _pickFolder,
        ),
      ],
    );
  }

  Widget _buildEmptyStatuses(BuildContext context, String treeUri) {
    final pal = NeoPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: NeoCard(
          color: pal.butter,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.photo_library_outlined, size: 52, color: pal.ink),
              const SizedBox(height: 12),
              Text(
                'لا توجد حالات حالياً في هذا المجلد',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: pal.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'شاهد الحالات داخل واتساب ثم اضغط تحديث، أو اختر مجلد .Statuses الصحيح.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: pal.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              NeoButton(
                label: 'تحديث',
                icon: Icons.refresh_rounded,
                onPressed: () => _loadStatuses(treeUri),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _pickFolder,
                  icon: const Icon(Icons.folder_open_rounded),
                  label: const Text('تغيير المجلد'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGrid(BuildContext context) {
    final pal = NeoPalette.of(context);

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.84,
      ),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final item = _items[index];
        final isSaving = _savingUris.contains(item.uri);
        final isSaved = _savedUris.contains(item.uri);

        return NeoCard(
          shadowOffset: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Container(
                  color: item.isVideo ? pal.sky : pal.butter,
                  child: Stack(
                    children: [
                      Center(
                        child: Icon(
                          item.isVideo
                              ? Icons.play_circle_fill_rounded
                              : Icons.image_rounded,
                          size: 48,
                          color: pal.ink,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: NeoTag(
                          text: item.isVideo ? 'فيديو' : 'صورة',
                          backgroundColor: AppColors.yellow,
                          foregroundColor: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: pal.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatBytes(item.sizeBytes),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: pal.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    NeoButton(
                      height: 36,
                      label: isSaved ? 'تم الحفظ' : 'حفظ',
                      icon: isSaved
                          ? Icons.check_circle_rounded
                          : Icons.download_rounded,
                      backgroundColor:
                          isSaved ? pal.mint : pal.primaryActionBg,
                      foregroundColor:
                          isSaved ? pal.ink : pal.primaryActionFg,
                      busy: isSaving,
                      onPressed: isSaving ? null : () => _saveStatus(item),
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

class _NumberedStepCard extends StatelessWidget {
  const _NumberedStepCard({
    required this.number,
    required this.color,
    required this.icon,
    required this.title,
    required this.body,
  });

  final String number;
  final Color color;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    return NeoCard(
      color: color,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                number,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: pal.ink,
                ),
              ),
              Icon(icon, size: 22, color: pal.ink),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: pal.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: pal.muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
