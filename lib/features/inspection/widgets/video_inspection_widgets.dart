import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme/app_colors.dart';

/// Video player for a local file with play/pause, scrub bar and duration
/// display. Shared by the gallery-video and live-recording flows so playback
/// behavior stays identical and resources are disposed in one place.
class LocalVideoPlayerCard extends StatefulWidget {
  const LocalVideoPlayerCard({
    super.key,
    required this.path,
    this.onReady,
  });

  final String path;

  /// Reports the clip duration once the player is initialized, so screens can
  /// show metadata without owning the player lifecycle.
  final ValueChanged<Duration>? onReady;

  @override
  State<LocalVideoPlayerCard> createState() => _LocalVideoPlayerCardState();
}

class _LocalVideoPlayerCardState extends State<LocalVideoPlayerCard> {
  VideoPlayerController? _player;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _open(widget.path);
  }

  @override
  void didUpdateWidget(covariant LocalVideoPlayerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      setState(() => _failed = false);
      _open(widget.path);
    }
  }

  Future<void> _open(String path) async {
    final old = _player;
    _player = null;
    if (old != null) {
      old.removeListener(_onPlayerChanged);
      try {
        await old.dispose();
      } catch (_) {
        // Replacing a broken player must not block the new one.
      }
    }

    final player = VideoPlayerController.file(File(path));
    _player = player;
    try {
      await player.initialize();
      if (!mounted || _player != player) {
        try {
          await player.dispose();
        } catch (_) {}
        return;
      }
      await player.seekTo(Duration.zero);
      await player.pause();
      if (!mounted || _player != player) {
        try {
          await player.dispose();
        } catch (_) {}
        return;
      }
      player.addListener(_onPlayerChanged);
      setState(() {});
      widget.onReady?.call(player.value.duration);
    } catch (_) {
      if (_player == player) {
        _player = null;
        try {
          await player.dispose();
        } catch (_) {}
        if (mounted) setState(() => _failed = true);
      }
    }
  }

  void _onPlayerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    final player = _player;
    _player = null;
    player?.removeListener(_onPlayerChanged);
    player?.dispose();
    super.dispose();
  }

  String _format(Duration value) {
    final minutes = value.inMinutes.toString().padLeft(2, '0');
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (_failed || _player == null) {
      return Container(
        height: 220,
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.videocam_off_rounded,
                size: 44,
                color: AppColors.danger,
              ),
              SizedBox(height: 10),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'تعذر تشغيل الفيديو. قد يكون الملف تالفًا أو صيغة غير مدعومة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.danger, fontSize: 12, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final player = _player!;
    if (!player.value.isInitialized) {
      return Container(
        height: 220,
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: player.value.aspectRatio,
            child: VideoPlayer(player),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            IconButton.filled(
              onPressed: () {
                if (player.value.isPlaying) {
                  player.pause();
                } else {
                  player.play();
                }
              },
              icon: Icon(
                player.value.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${_format(player.value.position)} / ${_format(player.value.duration)}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 4),
        VideoProgressIndicator(
          player,
          allowScrubbing: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ],
    );
  }
}

/// Honest notice shown on video flows: preview/validation run on-device while
/// server-side video analysis is not available yet. Never fakes a result.
class AnalysisUnavailablePanel extends StatelessWidget {
  const AnalysisUnavailablePanel({
    super.key,
    required this.isAr,
    this.confirmed = false,
  });

  final bool isAr;

  /// When true the panel states the video was validated and staged locally.
  final bool confirmed;

  @override
  Widget build(BuildContext context) {
    final (background, accent, text) = confirmed
        ? (
            AppColors.blueBg,
            AppColors.blue,
            isAr
                ? 'تم التحقق من الفيديو وتجهيزه للتحليل محليًا. لم يتم إرسال أي '
                    'بيانات إلى الخادم — سيتم تمكين الإرسال تلقائيًا عند اعتماد '
                    'نقطة نهاية تحليل الفيديو.'
                : 'Video validated and staged locally for analysis. Nothing '
                    'was sent to the server — sending will be enabled once the '
                    'video-analysis endpoint is approved.'
          )
        : (
            AppColors.warningBg,
            AppColors.warning,
            isAr
                ? 'تحليل الفيديو بالذكاء الاصطناعي غير متاح بعد في الخادم '
                    'الحالي. المعاينة والتحقق من صحة الملف يعملان على الجهاز '
                    'فقط، ولا تُرسل أي بيانات إلى الخادم.'
                : 'AI video analysis is not available on the server yet. '
                    'Preview and file validation run on-device only; nothing '
                    'is sent to the server.'
          );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            confirmed ? Icons.check_circle_outline : Icons.info_outline,
            color: accent,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: accent,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Product + batch context chips so video flows stay linked to the same
/// inspection context as the image flow.
class MediaContextChips extends StatelessWidget {
  const MediaContextChips({
    super.key,
    required this.productCode,
    required this.batchId,
    required this.isAr,
  });

  final String productCode;
  final String batchId;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final hasBatch = batchId.isNotEmpty && batchId != 'none';
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.inventory_2_outlined,
                  size: 13, color: AppColors.primary),
              const SizedBox(width: 5),
              Text(
                '${isAr ? 'المنتج' : 'Product'}: '
                '${inspectionProductLabel(productCode, isAr: isAr)}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.layers_outlined,
                  size: 13, color: AppColors.muted),
              const SizedBox(width: 5),
              Text(
                hasBatch
                    ? '${isAr ? 'الدفعة' : 'Batch'}: $batchId'
                    : (isAr ? 'بدون دفعة' : 'No batch'),
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One label/value line inside media metadata cards.
class MediaMetaRow extends StatelessWidget {
  const MediaMetaRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(
                label,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
}

/// Human-readable product name for media context chips.
String inspectionProductLabel(String code, {bool isAr = true}) =>
    switch (code.toLowerCase()) {
      'potato' || 'بطاطس' => isAr ? 'بطاطس' : 'Potato',
      'orange' || 'برتقال' => isAr ? 'برتقال' : 'Orange',
      'tomato' || 'طماطم' => isAr ? 'طماطم' : 'Tomato',
      'apple' || 'تفاح' => isAr ? 'تفاح' : 'Apple',
      _ => code.isEmpty ? '—' : code,
    };

/// Small helper kept here so both video screens render one consistent
/// metadata card instead of duplicating layouts.
class MediaMetadataCard extends StatelessWidget {
  const MediaMetadataCard({
    super.key,
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: children),
        ),
      );
}
