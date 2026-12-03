import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_preferences.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../data/inspection_media.dart';
import '../widgets/smart_camera_overlay_widget.dart';
import '../widgets/video_inspection_widgets.dart';
import 'live_inspection_view_model.dart';

/// Live video inspection mode: opens an in-app camera session, records video
/// directly, previews the recorded clip, and allows retake/confirm. The
/// recorded file stays on the device — video analysis is not available on the
/// backend yet, and no fake AI result is ever shown.
class LiveInspectionScreen extends StatefulWidget {
  const LiveInspectionScreen({super.key});

  @override
  State<LiveInspectionScreen> createState() => _LiveInspectionScreenState();
}

class _LiveInspectionScreenState extends State<LiveInspectionScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final vm = context.read<LiveInspectionViewModel>();
    if (state == AppLifecycleState.inactive) {
      vm.handleAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      // Restart the camera after backgrounding; error states wait for an
      // explicit retry so permission dialogs are not re-triggered in a loop.
      if (vm.phase == LivePhase.idle) vm.init();
    }
  }

  @override
  Widget build(BuildContext context) {
    final params = GoRouterState.of(context).uri.queryParameters;
    return ChangeNotifierProvider(
      create: (_) => LiveInspectionViewModel()..init(),
      child: _LiveBody(
        productCode: params['product'] ?? 'potato',
        batchId: params['batch'] ?? 'none',
      ),
    );
  }
}

class _LiveBody extends StatefulWidget {
  const _LiveBody({required this.productCode, required this.batchId});

  final String productCode;
  final String batchId;

  @override
  State<_LiveBody> createState() => _LiveBodyState();
}

class _LiveBodyState extends State<_LiveBody> {
  bool _confirmed = false;
  Duration? _clipDuration;

  Future<void> _confirmClip(LiveInspectionViewModel vm, bool isAr) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(isAr
            ? 'اعتماد الفيديو للمسار التحليلي'
            : 'Stage video for analysis'),
        content: Text(
          isAr
              ? 'تحليل الفيديو غير متاح حاليًا على الخادم؛ سيتم تسجيل جاهزية '
                  'الملف على الجهاز فقط بدون إرسال أي بيانات.'
              : 'Video analysis is not available on the server yet; the file '
                  'will be staged on-device only, with no data sent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(isAr ? 'رجوع' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(isAr ? 'تأكيد' : 'Confirm'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) setState(() => _confirmed = true);
  }

  Future<void> _retake(LiveInspectionViewModel vm) async {
    setState(() {
      _confirmed = false;
      _clipDuration = null;
    });
    await vm.discardRecording();
    await vm.init();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LiveInspectionViewModel>();
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return AppScaffold(
      title: isAr ? 'فحص مباشر بالفيديو' : 'Live Video Inspection',
      subtitle: isAr
          ? 'صورة حية من الكاميرا وتسجيل مباشر'
          : 'Live camera session and direct recording',
      showMenu: false,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          MediaContextChips(
            productCode: widget.productCode,
            batchId: widget.batchId,
            isAr: isAr,
          ),
          const SizedBox(height: 14),
          switch (vm.phase) {
            LivePhase.idle ||
            LivePhase.initializing =>
              _CameraLoadingCard(isAr: isAr),
            LivePhase.error => _CameraErrorCard(
                message: vm.errorMessage ?? '',
                isAr: isAr,
                onRetry: () => vm.init(),
              ),
            LivePhase.ready || LivePhase.recording => _CameraSessionBody(
                vm: vm,
                isAr: isAr,
                productCode: widget.productCode,
                batchId: widget.batchId,
              ),
            LivePhase.recorded => _buildRecordedSection(vm, isAr),
          },
          const SizedBox(height: 16),
          AnalysisUnavailablePanel(isAr: isAr, confirmed: _confirmed),
        ],
      ),
    );
  }

  Widget _buildRecordedSection(LiveInspectionViewModel vm, bool isAr) {
    final media = vm.recordedMedia;
    if (media == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                LocalVideoPlayerCard(
                  key: ValueKey(media.path),
                  path: media.path,
                  onReady: (duration) {
                    if (mounted) setState(() => _clipDuration = duration);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        MediaMetadataCard(
          children: [
            MediaMetaRow(
              label: isAr ? 'مدة التسجيل' : 'Duration',
              value: _clipDuration != null
                  ? InspectionMediaInfo(
                      path: media.path,
                      kind: InspectionMediaKind.video,
                      duration: _clipDuration,
                    ).durationLabel
                  : '—',
            ),
            MediaMetaRow(
              label: isAr ? 'حجم الملف' : 'File Size',
              value: media.sizeLabel,
            ),
            MediaMetaRow(
              label: isAr ? 'حالة الإرسال' : 'Submission',
              value: isAr
                  ? 'محفوظ على الجهاز — لا يُرسل للخادم'
                  : 'Stored on-device — not sent to server',
              valueColor: AppColors.warning,
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (!_confirmed) ...[
          FilledButton.icon(
            onPressed: () => _confirmClip(vm, isAr),
            icon: const Icon(Icons.task_alt_rounded),
            label: Text(
              isAr ? 'اعتماد الفيديو للتحليل' : 'Stage video for analysis',
            ),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          onPressed: () => _retake(vm),
          icon: const Icon(Icons.replay_rounded),
          label: Text(isAr ? 'إعادة التسجيل' : 'Record again'),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded, size: 16),
          label: Text(isAr ? 'رجوع لصفحة الفحص' : 'Back to inspection'),
        ),
      ],
    );
  }
}

class _CameraSessionBody extends StatelessWidget {
  const _CameraSessionBody({
    required this.vm,
    required this.isAr,
    required this.productCode,
    required this.batchId,
  });

  final LiveInspectionViewModel vm;
  final bool isAr;
  final String productCode;
  final String batchId;

  @override
  Widget build(BuildContext context) {
    final controller = vm.controller;
    if (controller == null || !controller.value.isInitialized) {
      return _CameraLoadingCard(isAr: isAr);
    }

    final recordedLabel =
        '${(vm.recordSeconds ~/ 60).toString().padLeft(2, '0')}:'
        '${(vm.recordSeconds % 60).toString().padLeft(2, '0')}';

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CameraPreview(controller),
                SmartCameraOverlayWidget(
                  isFlashOn: vm.isFlashOn,
                  isRecording: vm.isRecording,
                  onToggleFlash: vm.toggleFlash,
                  onGalleryPressed: vm.isRecording
                      ? null
                      : () => context.push(
                            '/inspection/video'
                            '?product=${Uri.encodeComponent(productCode)}'
                            '&batch=${Uri.encodeComponent(batchId)}',
                          ),
                  onCapturePressed:
                      vm.isRecording ? vm.stopRecording : vm.startRecording,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                vm.isRecording
                    ? Icons.radio_button_checked_rounded
                    : Icons.videocam_rounded,
                color: vm.isRecording ? AppColors.danger : AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  vm.isRecording
                      ? (isAr
                          ? 'جارٍ التسجيل الآن — اضغط إيقاف للإنهاء'
                          : 'Recording now — tap stop to finish')
                      : (isAr
                          ? 'اضغط زر التسجيل لبدء تسجيل فيديو المنتج'
                          : 'Tap the record button to start recording'),
                  style: TextStyle(
                    color: vm.isRecording
                        ? AppColors.danger
                        : AppColors.primaryDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (vm.isRecording) ...[
                Text(
                  recordedLabel,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CameraLoadingCard extends StatelessWidget {
  const _CameraLoadingCard({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 260,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 14),
            Text(
              isAr ? 'جارٍ تشغيل الكاميرا...' : 'Starting the camera...',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraErrorCard extends StatelessWidget {
  const _CameraErrorCard({
    required this.message,
    required this.isAr,
    required this.onRetry,
  });

  final String message;
  final bool isAr;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.no_photography_outlined,
              size: 40,
              color: AppColors.danger,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
            ),
          ],
        ),
      );
}
