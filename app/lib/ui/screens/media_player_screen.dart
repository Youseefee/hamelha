import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hammelni/models/models.dart';
import 'package:hammelni/services/services.dart';
import 'package:hammelni/theme/app_theme.dart';
import 'package:hammelni/ui/widgets/neo_widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

class MediaPlayerScreen extends StatefulWidget {
  const MediaPlayerScreen({
    super.key,
    required this.task,
    required this.downloads,
  });

  final DownloadTask task;
  final DownloadManagerService downloads;

  @override
  State<MediaPlayerScreen> createState() => _MediaPlayerScreenState();
}

class _MediaPlayerScreenState extends State<MediaPlayerScreen> {
  static const List<double> _speeds = <double>[0.5, 1.0, 1.25, 1.5, 2.0];

  VideoPlayerController? _videoController;
  AudioPlayer? _audioPlayer;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;

  bool _initializing = true;
  String? _error;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    final path = widget.task.filePath;
    if (path == null || path.isEmpty || !File(path).existsSync()) {
      setState(() {
        _initializing = false;
        _error = 'الملف غير موجود على الجهاز.';
      });
      return;
    }

    try {
      if (widget.task.isAudioOnly) {
        final player = AudioPlayer();
        _audioPlayer = player;
        final dur = await player.setFilePath(path);
        _duration = dur ?? Duration.zero;
        _posSub = player.positionStream.listen((pos) {
          if (mounted) setState(() => _position = pos);
        });
        _durSub = player.durationStream.listen((d) {
          if (mounted && d != null) setState(() => _duration = d);
        });
        _stateSub = player.playerStateStream.listen((state) {
          if (mounted) {
            setState(() => _isPlaying = state.playing);
          }
        });
        await player.play();
      } else {
        final controller = VideoPlayerController.file(File(path));
        _videoController = controller;
        await controller.initialize();
        controller.addListener(_onVideoTick);
        _duration = controller.value.duration;
        await controller.play();
      }

      if (mounted) {
        setState(() {
          _initializing = false;
          _isPlaying = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _error = 'تعذّر تشغيل هذا الملف داخل التطبيق.';
        });
      }
    }
  }

  void _onVideoTick() {
    final vc = _videoController;
    if (vc == null || !mounted) return;
    setState(() {
      _position = vc.value.position;
      _duration = vc.value.duration;
      _isPlaying = vc.value.isPlaying;
    });
  }

  Future<void> _togglePlay() async {
    if (_audioPlayer != null) {
      if (_isPlaying) {
        await _audioPlayer!.pause();
      } else {
        await _audioPlayer!.play();
      }
    } else if (_videoController != null) {
      if (_isPlaying) {
        await _videoController!.pause();
      } else {
        await _videoController!.play();
      }
    }
  }

  Future<void> _seekTo(Duration target) async {
    final clampedMs = target.inMilliseconds.clamp(
      0,
      _duration.inMilliseconds > 0 ? _duration.inMilliseconds : 0,
    );
    final next = Duration(milliseconds: clampedMs);
    if (_audioPlayer != null) {
      await _audioPlayer!.seek(next);
    } else if (_videoController != null) {
      await _videoController!.seekTo(next);
    }
  }

  Future<void> _skipBy(int seconds) async {
    await _seekTo(_position + Duration(seconds: seconds));
  }

  Future<void> _setSpeed(double speed) async {
    setState(() => _speed = speed);
    if (_audioPlayer != null) {
      await _audioPlayer!.setSpeed(speed);
    } else if (_videoController != null) {
      await _videoController!.setPlaybackSpeed(speed);
    }
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _audioPlayer?.dispose();
    _videoController?.removeListener(_onVideoTick);
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalMs =
        _duration.inMilliseconds > 0 ? _duration.inMilliseconds.toDouble() : 1.0;
    final currentMs = _position.inMilliseconds.toDouble().clamp(0.0, totalMs);

    return Scaffold(
      backgroundColor: AppColors.darkPaper,
      appBar: AppBar(
        backgroundColor: AppColors.darkPaper,
        foregroundColor: AppColors.darkText,
        title: Text(
          widget.task.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          PopupMenuButton<double>(
            tooltip: 'سرعة التشغيل',
            initialValue: _speed,
            onSelected: _setSpeed,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.yellow,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppColors.darkText, width: 1.5),
              ),
              child: Text(
                '${_speed}x',
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            itemBuilder: (_) => _speeds
                .map(
                  (s) => PopupMenuItem<double>(
                    value: s,
                    child: Text('${s}x'),
                  ),
                )
                .toList(),
          ),
          IconButton(
            tooltip: 'مشاركة',
            onPressed: () => widget.downloads.shareFile(widget.task),
            icon: const Icon(Icons.share_rounded, color: AppColors.darkText),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: _buildCanvas(),
              ),
            ),
            if (_error == null && !_initializing)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                decoration: const BoxDecoration(
                  color: AppColors.darkSurface,
                  border: Border(
                    top: BorderSide(color: AppColors.yellow, width: 2),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: AppColors.yellow,
                          inactiveTrackColor: Colors.white24,
                          thumbColor: AppColors.yellow,
                          overlayColor:
                              AppColors.yellow.withValues(alpha: 0.2),
                        ),
                        child: Slider(
                          value: currentMs,
                          min: 0,
                          max: totalMs,
                          onChanged: (v) =>
                              _seekTo(Duration(milliseconds: v.round())),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            formatDuration(_position),
                            style: const TextStyle(
                              color: AppColors.yellow,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            formatDuration(_duration),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          iconSize: 32,
                          color: AppColors.darkText,
                          tooltip: 'تقديم 10 ثوانٍ',
                          onPressed: () => _skipBy(10),
                          icon: const Icon(Icons.forward_10_rounded),
                        ),
                        const SizedBox(width: 24),
                        Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            color: AppColors.yellow,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Colors.black,
                                offset: Offset(3, 3),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: IconButton(
                            onPressed: _togglePlay,
                            icon: Icon(
                              _isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 36,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        IconButton(
                          iconSize: 32,
                          color: AppColors.darkText,
                          tooltip: 'ترجيع 10 ثوانٍ',
                          onPressed: () => _skipBy(-10),
                          icon: const Icon(Icons.replay_10_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCanvas() {
    if (_initializing) {
      return const CircularProgressIndicator(color: AppColors.yellow);
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.play_disabled_rounded,
                size: 56, color: Colors.white54),
            const SizedBox(height: 14),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 210,
              child: NeoButton(
                label: 'فتح بتطبيق خارجي',
                icon: Icons.open_in_new_rounded,
                backgroundColor: AppColors.yellow,
                foregroundColor: AppColors.ink,
                onPressed: () => widget.downloads.openFile(widget.task),
              ),
            ),
          ],
        ),
      );
    }

    if (widget.task.isAudioOnly) {
      return Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                color: AppColors.yellow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: AppColors.sky,
                    offset: Offset(6, 6),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: const Icon(
                Icons.music_note_rounded,
                size: 80,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 26),
            Text(
              widget.task.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (widget.task.author.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                widget.task.author,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      );
    }

    final vc = _videoController;
    if (vc == null || !vc.value.isInitialized) {
      return const SizedBox.shrink();
    }

    return AspectRatio(
      aspectRatio: vc.value.aspectRatio > 0 ? vc.value.aspectRatio : 16 / 9,
      child: GestureDetector(
        onTap: _togglePlay,
        child: VideoPlayer(vc),
      ),
    );
  }
}
