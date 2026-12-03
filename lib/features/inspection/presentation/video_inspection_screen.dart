import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_preferences.dart';
import '../../../core/utils/video_pre_validator.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/in_app_notifier.dart';
import '../data/inspection_media.dart';
import '../widgets/video_inspection_widgets.dart';

/// Gallery-video inspection mode: pick a video from the device gallery,
/// validate format/size on-device, preview it with playback controls, then
/// stage it. No data is sent anywhere — video analysis is not available on
/// the backend yet, and no fake AI result is ever shown.
class VideoInspectionScreen extends StatefulWidget {
  const VideoInspectionScreen({super.key});

  @override
  State<VideoInspectionScreen> createState() => _VideoInspectionScreenState();
}

class _VideoInspectionScreenState extends State<VideoInspectionScreen> {
  final ImagePicker _picker = ImagePicker();

  String? _videoPath;
  InspectionMediaInfo? _media;
  VideoValidationResult? _validation;
  bool _picking = false;
  bool _confirmed = false;

  Future<void> _pick() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await _picker.pickVideo(source: ImageSource.gallery);
      if (!mounted) return;
      if (picked == null) return; // user cancelled — keep current selection
      await _load(picked.path);
    } catch (_) {
      if (mounted) {
        InAppNotifier.error(
          context,
          'تعذر فتح المعرض. راجع صلاحيات التطبيق.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _load(String path) async {
    final validation = await VideoPreValidator.validate(File(path));
    if (!mounted) return;
    if (!validation.isValid) {
      setState(() {
        _validation = validation;
        _videoPath = null;
        _media = null;
        _confirmed = false;
      });
      return;
    }
    int? size;
    try {
      final file = File(path);
      if (await file.exists()) size = await file.length();
    } catch (_) {
      // Size display is cosmetic; absence must not block the flow.
    }
    setState(() {
      _validation = null;
      _videoPath = path;
      _media = InspectionMediaInfo(
        path: path,
        kind: InspectionMediaKind.video,
        sizeBytes: size,
      );
      _confirmed = false;
    });
  }

  void _remove() {
    setState(() {
      _videoPath = null;
      _media = null;
      _validation = null;
      _confirmed = false;
    });
  }

  Future<void> _confirm(bool isAr) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          isAr ? 'اعتماد الفيديو للمسار التحليلي' : 'Stage video for analysis',
        ),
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

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    final params = GoRouterState.of(context).uri.queryParameters;
    final productCode = params['product'] ?? 'potato';
    final batchId = params['batch'] ?? 'none';

    return AppScaffold(
      title: isAr ? 'رفع فيديو للفحص' : 'Video Inspection',
      subtitle: isAr
          ? 'اختر فيديو المنتج من المعرض ثم عاينه'
          : 'Pick a product video from the gallery and preview it',
      showMenu: false,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          MediaContextChips(
            productCode: productCode,
            batchId: batchId,
            isAr: isAr,
          ),
          const SizedBox(height: 16),
          if (_videoPath == null)
            _buildEmptyState(isAr)
          else
            ..._buildPreviewSection(isAr),
          const SizedBox(height: 16),
          AnalysisUnavailablePanel(isAr: isAr, confirmed: _confirmed),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isAr) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.video_library_rounded,
                  size: 44,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                isAr ? 'اختر فيديو المنتج' : 'Select a product video',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'MP4 · MOV · WEBM — Max 50 MB',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isAr
                      ? 'صورة واضحة للمنتج داخل الفيديو ترفع دقة التحليل مستقبلًا'
                      : 'A clear product view improves future analysis accuracy',
                  style: const TextStyle(
                    color: AppColors.warning,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (_validation != null && !_validation!.isValid)
          _ValidationErrorPanel(message: _validation!.message!),
        if (_validation != null && !_validation!.isValid)
          const SizedBox(height: 6),
        ElevatedButton.icon(
          onPressed: _picking ? null : _pick,
          icon: _picking
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.movie_creation_rounded),
          label: Text(
            isAr ? 'اختيار فيديو من المعرض' : 'Choose video from gallery',
          ),
        ),
      ],
    );
  }

  List<Widget> _buildPreviewSection(bool isAr) {
    final media = _media;
    if (media == null || _videoPath == null) return const [];

    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: LocalVideoPlayerCard(
            key: ValueKey(_videoPath!),
            path: _videoPath!,
            onReady: (duration) {
              if (!mounted || _media == null) return;
              setState(() {
                _media = InspectionMediaInfo(
                  path: _media!.path,
                  kind: InspectionMediaKind.video,
                  sizeBytes: _media!.sizeBytes,
                  duration: duration,
                );
              });
            },
          ),
        ),
      ),
      const SizedBox(height: 12),
      MediaMetadataCard(
        children: [
          MediaMetaRow(
            label: isAr ? 'اسم الملف' : 'File',
            value: media.fileName,
          ),
          MediaMetaRow(
            label: isAr ? 'الحجم' : 'Size',
            value: media.sizeLabel,
          ),
          MediaMetaRow(
            label: isAr ? 'المدة' : 'Duration',
            value: media.durationLabel,
          ),
          MediaMetaRow(
            label: isAr ? 'الصيغة' : 'Format',
            value: media.path.split('.').last.toUpperCase(),
            valueColor: AppColors.primary,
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
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _picking ? null : _pick,
              icon: const Icon(Icons.swap_horiz_rounded),
              label: Text(isAr ? 'استبدال' : 'Replace'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _remove,
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(isAr ? 'إزالة' : 'Remove'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      if (!_confirmed)
        FilledButton.icon(
          onPressed: () => _confirm(isAr),
          icon: const Icon(Icons.task_alt_rounded),
          label: Text(
            isAr ? 'اعتماد الفيديو للتحليل' : 'Stage video for analysis',
          ),
        ),
    ];
  }
}

class _ValidationErrorPanel extends StatelessWidget {
  const _ValidationErrorPanel({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.danger, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
}
