import 'package:flutter/material.dart';
import 'package:hammelni/models/models.dart';
import 'package:hammelni/services/services.dart';
import 'package:hammelni/theme/app_theme.dart';
import 'package:hammelni/ui/screens/media_player_screen.dart';
import 'package:hammelni/ui/widgets/neo_widgets.dart';

enum _CompletedFilter { all, video, audio }

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({
    super.key,
    required this.downloads,
    required this.onGoHome,
  });

  final DownloadManagerService downloads;
  final VoidCallback onGoHome;

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  int _tabIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  _CompletedFilter _filter = _CompletedFilter.all;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(DownloadTask task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الملف', style: TextStyle(fontWeight: FontWeight.w900)),
        content: Text('هل تريد حذف "${task.title}" من التحميلات؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.downloads.deleteDownload(task.id, deleteFile: true);
    }
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مسح سجل المكتملة',
            style: TextStyle(fontWeight: FontWeight.w900)),
        content: const Text(
          'سيتم إزالة العناصر المكتملة من القائمة (تبقى الملفات المحفوظة في مجلد Download/7mlne).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('مسح السجل'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.downloads.clearCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);

    return ListenableBuilder(
      listenable: widget.downloads,
      builder: (context, _) {
        final active = widget.downloads.activeTasks;
        final failedOrCancelled = widget.downloads.tasks
            .where((t) =>
                t.status == DownloadStatus.failed ||
                t.status == DownloadStatus.cancelled)
            .toList(growable: false);
        final activeAndFailed = <DownloadTask>[...active, ...failedOrCancelled];
        final completed = widget.downloads.completedTasks;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'التحميلات',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: pal.ink,
              ),
            ),
          ),
          body: Column(
            children: [
              // Neo-Brutalist Segmented Switcher
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: _TabPill(
                        label: 'جاري التحميل (${activeAndFailed.length})',
                        selected: _tabIndex == 0,
                        onTap: () => setState(() => _tabIndex = 0),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TabPill(
                        label: 'المكتملة (${completed.length})',
                        selected: _tabIndex == 1,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: _tabIndex == 0
                    ? _buildActiveTab(context, activeAndFailed)
                    : _buildCompletedTab(context, completed),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActiveTab(BuildContext context, List<DownloadTask> tasks) {
    final pal = NeoPalette.of(context);
    if (tasks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: NeoCard(
            color: pal.sky,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.yellow,
                    shape: BoxShape.circle,
                    border: Border.all(color: pal.border, width: 2),
                  ),
                  child: const Icon(
                    Icons.downloading_rounded,
                    size: 30,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'لا توجد تحميلات جارية حالياً',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: pal.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'الصق رابطاً في الرئيسية أو تصفح منصتك المفضلة لبدء التحميل.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: pal.muted,
                  ),
                ),
                const SizedBox(height: 18),
                NeoButton(
                  label: 'الانتقال للرئيسية',
                  icon: Icons.home_rounded,
                  onPressed: widget.onGoHome,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: tasks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _ActiveTaskCard(
        task: tasks[index],
        onCancel: () => widget.downloads.cancelDownload(tasks[index].id),
        onRetry: () => widget.downloads.retryDownload(tasks[index].id),
        onDelete: () =>
            widget.downloads.deleteDownload(tasks[index].id, deleteFile: true),
      ),
    );
  }

  Widget _buildCompletedTab(BuildContext context, List<DownloadTask> all) {
    final pal = NeoPalette.of(context);
    final query = _searchController.text.trim().toLowerCase();

    final filtered = all.where((t) {
      if (_filter == _CompletedFilter.video && t.isAudioOnly) return false;
      if (_filter == _CompletedFilter.audio && !t.isAudioOnly) return false;
      if (query.isNotEmpty && !t.title.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList(growable: false);

    if (all.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: NeoCard(
            color: pal.butter,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: pal.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: pal.border, width: 2),
                  ),
                  child: Icon(
                    Icons.folder_copy_outlined,
                    size: 28,
                    color: pal.ink,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'لا توجد ملفات مكتملة بعد',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: pal.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'ستظهر جميع الفيديوهات والملفات الصوتية المحمّلة هنا لتشغيلها بدون إنترنت.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: pal.ink,
                ),
                decoration: const InputDecoration(
                  hintText: 'ابحث في التحميلات المكتملة...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      children: [
                        _FilterChip(
                          label: 'الكل',
                          selected: _filter == _CompletedFilter.all,
                          onTap: () =>
                              setState(() => _filter = _CompletedFilter.all),
                        ),
                        _FilterChip(
                          label: 'فيديو',
                          selected: _filter == _CompletedFilter.video,
                          onTap: () =>
                              setState(() => _filter = _CompletedFilter.video),
                        ),
                        _FilterChip(
                          label: 'صوت',
                          selected: _filter == _CompletedFilter.audio,
                          onTap: () =>
                              setState(() => _filter = _CompletedFilter.audio),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _confirmClearHistory,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: pal.blush,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: pal.border, width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.delete_sweep_rounded,
                              size: 16, color: pal.ink),
                          const SizedBox(width: 4),
                          Text(
                            'مسح السجل',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: pal.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'لا توجد نتائج مطابقة للبحث.',
                    style: TextStyle(
                      color: pal.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final task = filtered[index];
                    return _CompletedTaskCard(
                      task: task,
                      onPlay: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MediaPlayerScreen(
                              task: task,
                              downloads: widget.downloads,
                            ),
                          ),
                        );
                      },
                      onShare: () => widget.downloads.shareFile(task),
                      onOpen: () => widget.downloads.openFile(task),
                      onDelete: () => _confirmDelete(task),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 130),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.yellow : pal.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: pal.border, width: 2),
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: pal.shadow,
                    offset: const Offset(3, 3),
                    blurRadius: 0,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.ink : pal.ink,
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.yellow : pal.surface,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: pal.border, width: 1.5),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? AppColors.ink : pal.ink,
          ),
        ),
      ),
    );
  }
}

class _ActiveTaskCard extends StatelessWidget {
  const _ActiveTaskCard({
    required this.task,
    required this.onCancel,
    required this.onRetry,
    required this.onDelete,
  });

  final DownloadTask task;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final VoidCallback onDelete;

  String get _statusText {
    switch (task.status) {
      case DownloadStatus.queued:
        return 'في الانتظار...';
      case DownloadStatus.downloading:
        return 'جاري التحميل';
      case DownloadStatus.saving:
        return 'جاري الدمج والحفظ...';
      case DownloadStatus.failed:
        return task.errorMessage ?? 'فشل التحميل';
      case DownloadStatus.cancelled:
        return 'تم الإلغاء';
      case DownloadStatus.completed:
        return 'مكتمل';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    final colors = Theme.of(context).colorScheme;
    final pct = (task.progress * 100).round();
    final isFailedOrCancelled = task.status == DownloadStatus.failed ||
        task.status == DownloadStatus.cancelled;

    return NeoCard(
      color: isFailedOrCancelled ? pal.blush : pal.surface,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TaskThumb(task: task),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: pal.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        NeoTag(
                          text: task.qualityLabel.isNotEmpty
                              ? task.qualityLabel
                              : task.extension.toUpperCase(),
                          backgroundColor: AppColors.yellow,
                          foregroundColor: AppColors.ink,
                        ),
                        NeoTag(
                          text: _statusText,
                          backgroundColor: isFailedOrCancelled
                              ? colors.errorContainer
                              : pal.sky,
                          foregroundColor: isFailedOrCancelled
                              ? colors.error
                              : pal.ink,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 10,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: pal.border, width: 1.5),
              color: pal.paper,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2.5),
              child: LinearProgressIndicator(
                value:
                    task.status == DownloadStatus.queued ? null : task.progress,
                minHeight: 10,
                color: isFailedOrCancelled ? colors.error : AppColors.yellow,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '$pct%',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: pal.ink,
                ),
              ),
              const SizedBox(width: 10),
              if (task.totalBytes > 0)
                Text(
                  '${formatBytes(task.receivedBytes)} / ${formatBytes(task.totalBytes)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: pal.muted,
                  ),
                ),
              const Spacer(),
              if (task.speedBytesPerSec > 0 && task.isActive)
                Text(
                  formatSpeed(task.speedBytesPerSec),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: pal.ink,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (task.isActive)
                OutlinedButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('إلغاء'),
                )
              else ...[
                OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('حذف'),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 150,
                  child: NeoButton(
                    height: 42,
                    label: 'إعادة المحاولة',
                    icon: Icons.refresh_rounded,
                    onPressed: onRetry,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _CompletedTaskCard extends StatelessWidget {
  const _CompletedTaskCard({
    required this.task,
    required this.onPlay,
    required this.onShare,
    required this.onOpen,
    required this.onDelete,
  });

  final DownloadTask task;
  final VoidCallback onPlay;
  final VoidCallback onShare;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    final colors = Theme.of(context).colorScheme;

    return NeoCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TaskThumb(task: task),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: pal.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        NeoTag(
                          text: task.isAudioOnly ? 'صوت' : 'فيديو',
                          backgroundColor:
                              task.isAudioOnly ? pal.blush : pal.sky,
                          foregroundColor: pal.ink,
                        ),
                        if (task.qualityLabel.isNotEmpty)
                          NeoTag(
                            text: task.qualityLabel,
                            backgroundColor: AppColors.yellow,
                            foregroundColor: AppColors.ink,
                          ),
                        NeoTag(
                          text: formatBytes(
                            task.totalBytes > 0
                                ? task.totalBytes
                                : task.receivedBytes,
                          ),
                          backgroundColor: pal.paper,
                          foregroundColor: pal.ink,
                        ),
                      ],
                    ),
                    if (task.publicDisplayPath != null &&
                        task.publicDisplayPath!.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(Icons.folder_rounded, size: 14, color: pal.ink),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              task.publicDisplayPath!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: pal.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: NeoButton(
                  height: 40,
                  label: 'تشغيل',
                  icon: Icons.play_arrow_rounded,
                  onPressed: onPlay,
                ),
              ),
              const SizedBox(width: 10),
              NeoCircleIconBtn(
                size: 38,
                iconSize: 18,
                tooltip: 'مشاركة',
                backgroundColor: pal.sky,
                onPressed: onShare,
                icon: Icons.share_rounded,
              ),
              const SizedBox(width: 6),
              NeoCircleIconBtn(
                size: 38,
                iconSize: 18,
                tooltip: 'فتح',
                backgroundColor: pal.butter,
                onPressed: onOpen,
                icon: Icons.open_in_new_rounded,
              ),
              const SizedBox(width: 6),
              NeoCircleIconBtn(
                size: 38,
                iconSize: 18,
                tooltip: 'حذف',
                backgroundColor: pal.blush,
                foregroundColor: colors.error,
                onPressed: onDelete,
                icon: Icons.delete_outline_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TaskThumb extends StatelessWidget {
  const _TaskThumb({required this.task});

  final DownloadTask task;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    return Container(
      width: 84,
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: pal.border, width: 1.8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: task.thumbnailUrl != null && task.thumbnailUrl!.isNotEmpty
            ? Image.network(
                task.thumbnailUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholder(pal),
              )
            : _placeholder(pal),
      ),
    );
  }

  Widget _placeholder(NeoPalette pal) {
    return Container(
      color: task.isAudioOnly ? pal.blush : pal.sky,
      child: Icon(
        task.isAudioOnly ? Icons.music_note_rounded : Icons.videocam_rounded,
        color: pal.ink,
        size: 28,
      ),
    );
  }
}
