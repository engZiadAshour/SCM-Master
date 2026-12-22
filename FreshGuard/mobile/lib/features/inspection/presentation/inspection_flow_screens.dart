import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_preferences.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/section_title.dart';
import 'inspection_view_model.dart';
import '../data/inspection_model.dart';
import '../../../core/services/report_export_service.dart';

// ─── New Inspection ───────────────────────────────────────────────────────────

class NewInspectionScreen extends StatefulWidget {
  const NewInspectionScreen({super.key});

  @override
  State<NewInspectionScreen> createState() => _NewInspectionScreenState();
}

class _NewInspectionScreenState extends State<NewInspectionScreen> {
  String _product = 'orange';
  String _batch = 'B-2026-107';

  void _pushCapture(BuildContext context, String mode) {
    context.push(
      '/inspection/capture'
      '?mode=$mode'
      '&product=${Uri.encodeComponent(_product)}'
      '&batch=${Uri.encodeComponent(_batch)}',
    );
  }

  void _pushMedia(BuildContext context, String route) {
    context.push(
      '$route'
      '?product=${Uri.encodeComponent(_product)}'
      '&batch=${Uri.encodeComponent(_batch)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    final products = isAr
        ? const [
            ('potato', 'بطاطس', Icons.eco_rounded),
            ('tomato', 'طماطم', Icons.fiber_manual_record_rounded),
            ('orange', 'برتقال', Icons.circle_outlined),
            ('apple', 'تفاح', Icons.apple_rounded),
          ]
        : const [
            ('potato', 'Potato', Icons.eco_rounded),
            ('tomato', 'Tomato', Icons.fiber_manual_record_rounded),
            ('orange', 'Orange', Icons.circle_outlined),
            ('apple', 'Apple', Icons.apple_rounded),
          ];
    final availableProducts = AppConfig.useMockData
        ? products
        : products.where((product) => product.$1 == 'orange').toList();

    return AppScaffold(
      title: isAr ? 'فحص جديد' : 'New Inspection',
      subtitle:
          isAr ? 'ابدأ عملية فحص جودة جديدة' : 'Start a new quality inspection',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        // ── Intro banner ──────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryDark, AppColors.primary],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(children: [
            const Icon(Icons.document_scanner_outlined,
                color: Colors.white, size: 32),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'فحص جودة بالذكاء الاصطناعي'
                          : 'AI Quality Inspection',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr
                          ? 'حدد المنتج والدفعة ثم اختر طريقة الفحص المناسبة.'
                          : 'Select product & batch, then choose how to inspect.',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.80),
                          fontSize: 12,
                          height: 1.4),
                    ),
                  ]),
            ),
          ]),
        ),
        const SizedBox(height: 24),

        // ── Product selection ─────────────────────────────────────────
        SectionTitle(
          isAr ? 'نوع المنتج' : 'Product Type',
          icon: Icons.inventory_2_outlined,
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 2.5,
          children: availableProducts
              .map((p) => _ProductTile(
                    code: p.$1,
                    label: p.$2,
                    icon: p.$3,
                    selected: _product == p.$1,
                    onTap: () => setState(() => _product = p.$1),
                  ))
              .toList(),
        ),

        const SizedBox(height: 22),

        // ── Batch selection ───────────────────────────────────────────
        SectionTitle(
          isAr ? 'دفعة الإنتاج' : 'Production Batch',
          icon: Icons.layers_outlined,
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _batch,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              items: [
                DropdownMenuItem(
                    value: 'B-2026-107',
                    child: _BatchItem('B-2026-107',
                        isAr ? 'خط أ · بطاطس' : 'Line A · Potato')),
                DropdownMenuItem(
                    value: 'B-2026-106',
                    child: _BatchItem('B-2026-106',
                        isAr ? 'خط ب · برتقال' : 'Line B · Orange')),
                DropdownMenuItem(
                    value: 'B-2026-105',
                    child: _BatchItem('B-2026-105',
                        isAr ? 'خط أ · طماطم' : 'Line A · Tomato')),
                DropdownMenuItem(
                    value: 'B-2026-104',
                    child: _BatchItem(
                        'B-2026-104', isAr ? 'خط ج · تفاح' : 'Line C · Apple')),
                DropdownMenuItem(
                  value: 'none',
                  child: Row(children: [
                    const Icon(Icons.remove_circle_outline,
                        color: AppColors.muted, size: 18),
                    const SizedBox(width: 8),
                    Text(isAr ? 'بدون دفعة' : 'No batch'),
                  ]),
                ),
              ],
              onChanged: (v) => setState(() => _batch = v ?? 'B-2026-107'),
            ),
          ),
        ),

        const SizedBox(height: 22),

        // ── Tip box ───────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            const Icon(Icons.tips_and_updates_outlined,
                color: AppColors.primary, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'نصيحة لصورة أفضل' : 'Tips for a better photo',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                          fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr
                          ? '• إضاءة جيدة وطبيعية\n• تجنب الظلال والانعكاسات\n• المنتج واضح في المركز\n• لا صور مهتزة أو مقلوبة'
                          : '• Good natural lighting\n• Avoid shadows and reflections\n• Product clearly centered\n• No blurry or rotated photos',
                      style: const TextStyle(
                          color: AppColors.primaryDark,
                          height: 1.6,
                          fontSize: 12),
                    ),
                  ]),
            ),
          ]),
        ),
        const SizedBox(height: 24),

        // ── Inspection method selection ───────────────────────────────
        SectionTitle(
          isAr ? 'طريقة الفحص' : 'Inspection Method',
          icon: Icons.camera_alt_outlined,
        ),
        const SizedBox(height: 12),
        _ModeTile(
          icon: Icons.photo_camera_rounded,
          color: AppColors.primary,
          title: isAr ? 'التقاط صورة' : 'Take Photo',
          subtitle: isAr
              ? 'فتح الكاميرا والتقاط صورة للمنتج'
              : 'Open the camera and capture a product image',
          isAr: isAr,
          onTap: () => _pushCapture(context, 'camera'),
        ),
        const SizedBox(height: 10),
        _ModeTile(
          icon: Icons.photo_library_rounded,
          color: AppColors.primary,
          title: isAr ? 'اختيار صورة' : 'Select Image',
          subtitle: isAr
              ? 'اختيار صورة موجودة من المعرض'
              : 'Choose an existing image from the gallery',
          isAr: isAr,
          onTap: () => _pushCapture(context, 'gallery'),
        ),
        const SizedBox(height: 10),
        _ModeTile(
          icon: Icons.video_library_rounded,
          color: AppColors.blue,
          title: isAr ? 'رفع فيديو' : 'Upload Video',
          subtitle: isAr
              ? 'اختيار فيديو من المعرض ومعاينته قبل الاعتماد'
              : 'Select a gallery video and preview it first',
          isAr: isAr,
          onTap: () => _pushMedia(context, '/inspection/video'),
        ),
        const SizedBox(height: 10),
        _ModeTile(
          icon: Icons.videocam_rounded,
          color: AppColors.warning,
          title: isAr ? 'فحص مباشر بالفيديو' : 'Live Video Inspection',
          subtitle: isAr
              ? 'فتح الكاميرا وتسجيل فيديو مباشر للمنتج'
              : 'Open the camera and record live video',
          isAr: isAr,
          onTap: () => _pushMedia(context, '/inspection/live'),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: () => context.go('/inspection/history'),
          icon: const Icon(Icons.history_rounded),
          label: Text(isAr ? 'عرض السجل السابق' : 'View previous history'),
        ),
      ]),
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.code,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String code, label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(children: [
            Icon(icon,
                color: selected ? Colors.white : AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.text,
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ]),
        ),
      );
}

class _BatchItem extends StatelessWidget {
  const _BatchItem(this.id, this.label);
  final String id, label;

  @override
  Widget build(BuildContext context) => Row(children: [
        const Icon(Icons.layers_rounded, color: AppColors.primary, size: 18),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(id,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          Text(label,
              style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        ]),
      ]);
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.isAr,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title, subtitle;
  final bool isAr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                            height: 1.35)),
                  ],
                ),
              ),
              Icon(
                isAr
                    ? Icons.arrow_back_ios_rounded
                    : Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppColors.muted,
              ),
            ]),
          ),
        ),
      );
}

// ─── Capture Image ────────────────────────────────────────────────────────────

class CaptureImageScreen extends StatelessWidget {
  const CaptureImageScreen({super.key, this.mode = 'any'});

  /// Entry point that opened this screen: 'camera' highlights taking a new
  /// photo, 'gallery' highlights choosing an existing image, and 'any' keeps
  /// the original combined layout. Both paths remain available in every mode.
  final String mode;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final params = GoRouterState.of(context).uri.queryParameters;
    final product = params['product'] ?? 'orange';
    final batch = params['batch'] ?? 'none';
    final isAr = context.read<AppPreferences>().locale.languageCode == 'ar';
    try {
      final file = await ImagePicker()
          .pickImage(source: source, imageQuality: 90, maxWidth: 1920);
      if (file != null && context.mounted) {
        context.push(
          '/inspection/preview'
          '?path=${Uri.encodeComponent(file.path)}'
          '&product=${Uri.encodeComponent(product)}'
          '&batch=${Uri.encodeComponent(batch)}',
        );
      }
    } catch (error) {
      debugPrint('Image pick failed: $error');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تعذر فتح الكاميرا. راجع الصلاحيات.'
                  : 'Could not open camera. Check permissions.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    final (title, subtitle) = switch (mode) {
      'camera' => (
          isAr ? 'التقاط صورة' : 'Take Photo',
          isAr ? 'صورة واحدة واضحة لكل فحص' : 'One clear photo per inspection',
        ),
      'gallery' => (
          isAr ? 'اختيار صورة' : 'Select Image',
          isAr
              ? 'اختر صورة موجودة من المعرض'
              : 'Choose an existing image from the gallery',
        ),
      _ => (
          isAr ? 'إضافة صورة' : 'Add Photo',
          isAr ? 'صورة واحدة واضحة لكل فحص' : 'One clear photo per inspection',
        ),
    };

    return AppScaffold(
      title: title,
      subtitle: subtitle,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(children: [
          // ── Preview placeholder ───────────────────────────────────
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    style: BorderStyle.solid,
                    width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 90,
                    height: 90,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add_a_photo_outlined,
                        size: 44, color: AppColors.primary),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isAr ? 'أضف صورة المنتج' : 'Add product photo',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr
                        ? 'JPG · PNG — حد أقصى 5 ميجابايت'
                        : 'JPG · PNG — Max 5 MB',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.warningBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isAr
                          ? 'اجعل المنتج واضحًا في المنتصف'
                          : 'Keep the product clearly centered',
                      style: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 11,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── Buttons ───────────────────────────────────────────────
          // Primary action follows the entry mode; both paths stay available.
          if (mode == 'gallery') ...[
            ElevatedButton.icon(
              onPressed: () => _pick(context, ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(isAr ? 'اختيار من المعرض' : 'Choose from Gallery'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _pick(context, ImageSource.camera),
              icon: const Icon(Icons.camera_alt_rounded),
              label: Text(isAr ? 'أو فتح الكاميرا' : 'Or open camera'),
            ),
          ] else ...[
            ElevatedButton.icon(
              onPressed: () => _pick(context, ImageSource.camera),
              icon: const Icon(Icons.camera_alt_rounded),
              label: Text(isAr ? 'فتح الكاميرا' : 'Open Camera'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _pick(context, ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(
                isAr
                    ? (mode == 'camera'
                        ? 'أو اختيار من المعرض'
                        : 'اختيار من المعرض')
                    : (mode == 'camera'
                        ? 'Or choose from Gallery'
                        : 'Choose from Gallery'),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

// ─── Image Preview ────────────────────────────────────────────────────────────

class ImagePreviewScreen extends StatelessWidget {
  const ImagePreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    final params = GoRouterState.of(context).uri.queryParameters;
    final path = params['path'];

    return AppScaffold(
      title: isAr ? 'معاينة الصورة' : 'Preview Photo',
      subtitle: isAr
          ? 'تأكد من وضوح الصورة قبل الإرسال'
          : 'Ensure photo is clear before sending',
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(children: [
          // ── Image preview ─────────────────────────────────────────
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border)),
              clipBehavior: Clip.antiAlias,
              child: path == null
                  ? Center(
                      child: Icon(Icons.image_outlined,
                          size: 90,
                          color: AppColors.primary.withValues(alpha: 0.5)))
                  : Image.file(
                      File(path),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.broken_image_outlined,
                              size: 70, color: AppColors.muted)),
                    ),
            ),
          ),

          const SizedBox(height: 14),

          // ── Checklist ─────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              _CheckRow(
                icon: Icons.check_circle_outline,
                color: AppColors.primary,
                text: isAr
                    ? 'المنتج ظاهر بوضوح ومُضاء جيدًا'
                    : 'Product clearly visible and well-lit',
              ),
              const SizedBox(height: 6),
              _CheckRow(
                icon: Icons.check_circle_outline,
                color: AppColors.primary,
                text: isAr
                    ? 'لا ظلال أو انعكاسات مشوِّهة'
                    : 'No distorting shadows or reflections',
              ),
              const SizedBox(height: 6),
              _CheckRow(
                icon: Icons.info_outline,
                color: AppColors.warning,
                text: isAr
                    ? 'نتيجة AI ليست حكمًا نهائيًا على سلامة المنتج'
                    : 'AI result is not a final safety verdict',
              ),
            ]),
          ),

          const SizedBox(height: 18),

          ElevatedButton.icon(
            onPressed: () {
              final encodedPath = Uri.encodeComponent(path ?? '');
              final encodedBatch =
                  Uri.encodeComponent(params['batch'] ?? 'none');
              final encodedProduct =
                  Uri.encodeComponent(params['product'] ?? 'potato');
              context.go('/inspection/processing'
                  '?path=$encodedPath'
                  '&batch=$encodedBatch'
                  '&product=$encodedProduct');
            },
            icon: const Icon(Icons.cloud_upload_outlined),
            label: Text(isAr ? 'إرسال للتحليل' : 'Send for Analysis'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(isAr ? 'التقاط صورة أخرى' : 'Retake photo'),
          ),
        ]),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow(
      {required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ]);
}

// ─── Processing ───────────────────────────────────────────────────────────────

class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen>
    with SingleTickerProviderStateMixin {
  bool _started = false;
  bool _navigated = false;
  int? _expectedGeneration;
  String _imagePath = '';
  String _productType = 'orange';
  String? _batchId;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  void _startSubmission() {
    final vm = context.read<InspectionViewModel>();
    vm.reset();
    _expectedGeneration = vm.submissionGeneration + 1;
    _navigated = false;
    vm.submit(
      imagePath: _imagePath,
      productType: _productType,
      batchId: _batchId,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final query = GoRouterState.of(context).uri.queryParameters;
    _imagePath = query['path'] ?? '';
    _productType = query['product'] ?? 'orange';
    _batchId = query['batch'] == 'none' ? null : query['batch'];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startSubmission();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return Consumer<InspectionViewModel>(
      builder: (context, vm, _) {
        final isCurrentSubmission = _expectedGeneration != null &&
            vm.submissionGeneration == _expectedGeneration;
        if (isCurrentSubmission &&
            vm.phase == InspectionPhase.completed &&
            vm.inspection != null &&
            !_navigated) {
          _navigated = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final item = vm.inspection!;
            context.go(
              '/inspection/result'
              '?id=${Uri.encodeComponent(item.id)}'
              '&class=${Uri.encodeComponent(item.predictedClass ?? '')}'
              '&confidence=${item.confidence ?? 0}'
              '&review=${item.reviewRequired}',
            );
          });
        }

        final failed =
            isCurrentSubmission && vm.phase == InspectionPhase.failed;

        return AppScaffold(
          title: failed
              ? (isAr ? 'تعذر إكمال الفحص' : 'Inspection Failed')
              : (isAr ? 'جارٍ تحليل الصورة' : 'Analysing image'),
          subtitle: failed
              ? (isAr
                  ? 'راجع السبب ثم حاول مرة أخرى'
                  : 'Review reason then retry')
              : (isAr
                  ? 'يمكنك متابعة الحالة لاحقًا من السجل'
                  : 'You can track status later from history'),
          showMenu: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ── Animated icon ───────────────────────────────────
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) => Transform.scale(
                      scale: failed ? 1.0 : 1.0 + _pulseController.value * 0.06,
                      child: child,
                    ),
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: failed
                            ? AppColors.dangerBg
                            : AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(34),
                      ),
                      child: Icon(
                        failed
                            ? Icons.error_outline_rounded
                            : Icons.psychology_alt_outlined,
                        size: 64,
                        color: failed ? AppColors.danger : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ── Status text ─────────────────────────────────────
                  Text(
                    failed
                        ? (isAr ? 'لم يكتمل الفحص' : 'Inspection incomplete')
                        : vm.phase == InspectionPhase.uploading
                            ? (isAr
                                ? 'جارٍ رفع الصورة...'
                                : 'Uploading image...')
                            : (isAr
                                ? 'الفحص مسجل — جارٍ المعالجة...'
                                : 'Inspection registered — processing...'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),

                  if (isCurrentSubmission && vm.inspection != null && !failed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${isAr ? 'رقم الفحص:' : 'Inspection ID:'} ${vm.inspection!.id}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary),
                      ),
                    ),

                  if (isCurrentSubmission && vm.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          vm.errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: AppColors.danger,
                              height: 1.5,
                              fontSize: 13),
                        ),
                      ),
                    ),

                  const SizedBox(height: 24),

                  if (!failed)
                    const LinearProgressIndicator(
                      minHeight: 6,
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),

                  const SizedBox(height: 24),

                  if (failed) ...[
                    ElevatedButton.icon(
                      onPressed: _startSubmission,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/inspection/history'),
                      icon: const Icon(Icons.history_rounded),
                      label: Text(
                          isAr ? 'العودة لسجل الفحوصات' : 'Back to history'),
                    ),
                  ] else
                    OutlinedButton.icon(
                      onPressed: () => context.go('/inspection/history'),
                      icon: const Icon(Icons.pending_actions),
                      label: Text(isAr ? 'متابعة الفحص لاحقًا' : 'Track later'),
                    ),
                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.warningBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isAr
                          ? 'درجة الثقة هي تقدير النموذج للتصنيف وليست حكمًا نهائيًا على سلامة المنتج.'
                          : 'Confidence is the model\'s classification estimate, not a final food safety verdict.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.warning, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Result ───────────────────────────────────────────────────────────────────

class InspectionResultScreen extends StatelessWidget {
  const InspectionResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    final query = GoRouterState.of(context).uri.queryParameters;
    final id = query['id'] ?? 'FG-DEMO';
    final predictedClass = query['class'] ?? '';
    final double confidence =
        (double.tryParse(query['confidence'] ?? '') ?? 0.0)
            .clamp(0.0, 1.0)
            .toDouble();
    final reviewRequired = query['review'] == 'true';
    final isHealthy = predictedClass == 'fresh_healthy';

    final (resultLabel, resultIcon, resultColor) = isHealthy
        ? (
            isAr ? 'سليم ظاهريًا' : 'Visually Healthy',
            Icons.eco_outlined,
            AppColors.primary,
          )
        : predictedClass == 'suspected_spoilage'
            ? (
                isAr ? 'اشتباه تلف ظاهري' : 'Suspected Spoilage',
                Icons.rate_review_outlined,
                AppColors.warning,
              )
            : (
                isAr ? 'نتيجة غير حاسمة' : 'Uncertain Result',
                Icons.help_outline_rounded,
                AppColors.blue,
              );

    return AppScaffold(
      title: isAr ? 'نتيجة الفحص' : 'Inspection Result',
      subtitle: id,
      child: ListView(padding: const EdgeInsets.all(18), children: [
        // ── Result hero ───────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: resultColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: resultColor.withValues(alpha: 0.3)),
          ),
          child: Column(children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: resultColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(resultIcon, size: 44, color: resultColor),
            ),
            const SizedBox(height: 14),
            Text(
              resultLabel,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: resultColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: resultColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${isAr ? 'رقم الفحص:' : 'ID:'} $id',
                style: TextStyle(
                    color: resultColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),

        // ── Confidence card ───────────────────────────────────────────
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.bar_chart_rounded,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  isAr ? 'درجة ثقة النموذج' : 'Model Confidence',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ]),
              const SizedBox(height: 14),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(
                  '${(confidence * 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: confidence < 0.60
                          ? AppColors.danger
                          : confidence < 0.75
                              ? AppColors.warning
                              : AppColors.primary),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    isAr ? 'ثقة التصنيف' : 'classification confidence',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: confidence,
                  minHeight: 10,
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation(
                    confidence < 0.60
                        ? AppColors.danger
                        : confidence < 0.75
                            ? AppColors.warning
                            : AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isAr
                      ? 'درجة الثقة تعبّر عن ثقة النموذج في تصنيفه، وليست احتمال سلامة المنتج للاستهلاك.'
                      : 'Confidence reflects model classification certainty, not food safety probability.',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.warning, height: 1.5),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // ── Review status ─────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color:
                reviewRequired ? AppColors.warningBg : AppColors.primaryLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: reviewRequired
                  ? AppColors.warning.withValues(alpha: 0.4)
                  : AppColors.primary.withValues(alpha: 0.3),
            ),
          ),
          child: Row(children: [
            Icon(
              reviewRequired
                  ? Icons.pending_actions_rounded
                  : Icons.verified_outlined,
              color: reviewRequired ? AppColors.warning : AppColors.primary,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reviewRequired
                          ? (isAr
                              ? 'مطلوب مراجعة بشرية'
                              : 'Human review required')
                          : (isAr ? 'لا مراجعة مطلوبة' : 'No review required'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: reviewRequired
                            ? AppColors.warning
                            : AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      reviewRequired
                          ? (isAr
                              ? 'الاشتباه لا يعني الرفض — القرار النهائي للمراجع البشري.'
                              : 'Suspicion ≠ rejection — final decision rests with the human reviewer.')
                          : (isAr
                              ? 'النتيجة لا تستلزم تدخلًا بشريًا حاليًا.'
                              : 'Result does not require human intervention currently.'),
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: reviewRequired
                            ? AppColors.warning
                            : AppColors.primary,
                      ),
                    ),
                  ]),
            ),
          ]),
        ),
        const SizedBox(height: 22),

        ElevatedButton(
          onPressed: () => context.go('/inspection/history'),
          child: Text(isAr ? 'عرض سجل الفحوصات' : 'View Inspection History'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => context.go('/inspection/new'),
          child: Text(isAr ? 'بدء فحص جديد' : 'Start New Inspection'),
        ),
      ]),
    );
  }
}

// ─── Inspection History ───────────────────────────────────────────────────────

class InspectionHistoryScreen extends StatefulWidget {
  const InspectionHistoryScreen({super.key});

  @override
  State<InspectionHistoryScreen> createState() =>
      _InspectionHistoryScreenState();
}

class _InspectionHistoryScreenState extends State<InspectionHistoryScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<InspectionViewModel>().loadHistory();
    });
  }

  Future<void> _export(List<InspectionModel> items) async {
    try {
      final file = await ReportExportService.exportInspectionsToCsv(items);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.mounted &&
                context.read<AppPreferences>().locale.languageCode == 'ar'
            ? 'تم تصدير ${items.length} فحص: ${file.path}'
            : 'Exported ${items.length} inspections: ${file.path}'),
      ));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('تعذر تصدير التقرير.'),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return Consumer<InspectionViewModel>(
      builder: (context, vm, _) {
        final filtered = switch (_filter) {
          'pending' => vm.history
              .where((e) => e.reviewStatus == 'pending_review')
              .toList(),
          'completed' => vm.history
              .where((e) =>
                  e.status == 'completed' && e.reviewStatus != 'pending_review')
              .toList(),
          'offline' =>
            vm.history.where((e) => e.status == 'queued_offline').toList(),
          _ => vm.history,
        };

        return AppScaffold(
          title: isAr ? 'سجل الفحوصات' : 'Inspection History',
          subtitle: isAr
              ? '${vm.history.length} فحص مسجل'
              : '${vm.history.length} inspections recorded',
          child: Column(children: [
            // ── Filter bar ──────────────────────────────────────────
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                children: [
                  _FilterChip(
                      label: isAr ? 'الكل' : 'All',
                      count: vm.history.length,
                      selected: _filter == 'all',
                      onTap: () => setState(() => _filter = 'all')),
                  const SizedBox(width: 8),
                  _FilterChip(
                      label: isAr ? 'مراجعة' : 'Review',
                      count: vm.history
                          .where((e) => e.reviewStatus == 'pending_review')
                          .length,
                      selected: _filter == 'pending',
                      color: AppColors.warning,
                      onTap: () => setState(() => _filter = 'pending')),
                  const SizedBox(width: 8),
                  _FilterChip(
                      label: isAr ? 'مكتمل' : 'Completed',
                      count: vm.history
                          .where((e) =>
                              e.status == 'completed' &&
                              e.reviewStatus != 'pending_review')
                          .length,
                      selected: _filter == 'completed',
                      onTap: () => setState(() => _filter = 'completed')),
                  const SizedBox(width: 8),
                  _FilterChip(
                      label: isAr ? 'غير متصل' : 'Offline',
                      count: vm.history
                          .where((e) => e.status == 'queued_offline')
                          .length,
                      selected: _filter == 'offline',
                      color: AppColors.blue,
                      onTap: () => setState(() => _filter = 'offline')),
                ],
              ),
            ),

            // ── Top bar ─────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
              child: Row(children: [
                Expanded(
                  child: Text(
                    '${filtered.length} ${isAr ? 'نتيجة' : 'results'}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.muted),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: filtered.isEmpty ? null : () => _export(filtered),
                  icon: const Icon(Icons.file_download_outlined, size: 16),
                  label: Text(isAr ? 'تصدير CSV' : 'Export CSV',
                      style: const TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size.zero,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ]),
            ),

            if (vm.historyError != null)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(children: [
                    const Icon(Icons.error_outline,
                        color: AppColors.danger, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(vm.historyError!,
                            style: const TextStyle(
                                color: AppColors.danger, fontSize: 12))),
                  ]),
                ),
              ),

            if (vm.isLoadingHistory && vm.history.isEmpty)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (filtered.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inbox_outlined,
                          size: 56,
                          color: AppColors.muted.withValues(alpha: 0.5)),
                      const SizedBox(height: 12),
                      Text(
                        isAr
                            ? 'لا توجد فحوصات في هذا التصفية.'
                            : 'No inspections in this filter.',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: RefreshIndicator(
                  onRefresh: vm.loadHistory,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return _HistoryCard(item: item, isAr: isAr);
                    },
                  ),
                ),
              ),
          ]),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.color,
  });
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? c : c.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.withValues(alpha: 0.5)),
        ),
        child: Row(children: [
          Text(label,
              style: TextStyle(
                color: selected ? Colors.white : c,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              )),
          if (count > 0) ...[
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.3)
                    : c.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                    color: selected ? Colors.white : c,
                    fontSize: 10,
                    fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item, required this.isAr});
  final InspectionModel item;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final isOffline = item.status == 'queued_offline';
    final isPending = item.reviewStatus == 'pending_review';
    final isAccepted = item.humanDecision == 'accepted';
    final isRejected = item.humanDecision == 'rejected';

    final (statusColor, statusLabel) = isOffline
        ? (AppColors.blue, isAr ? 'مسودة دون اتصال' : 'Offline draft')
        : isPending
            ? (AppColors.warning, isAr ? 'مراجعة معلقة' : 'Pending review')
            : isAccepted
                ? (AppColors.primary, isAr ? 'مقبول' : 'Accepted')
                : isRejected
                    ? (AppColors.danger, isAr ? 'مرفوض' : 'Rejected')
                    : (AppColors.primary, isAr ? 'مكتمل' : 'Completed');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/inspection/details', extra: item),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            // Product icon
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_productIcon(item.productType),
                  color: statusColor, size: 24),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text(
                      '${isAr ? 'فحص' : 'Inspection'} #${item.id}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(statusLabel,
                          style: TextStyle(
                              color: statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Text(
                    '${_productName(item.productType, isAr: isAr)} · ${item.batchId ?? (isAr ? 'بدون دفعة' : 'No batch')}',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  if (item.confidence != null)
                    Text(
                      '${isAr ? 'ثقة:' : 'Conf:'} ${(item.confidence! * 100).toStringAsFixed(0)}%',
                      style:
                          const TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                ],
              ),
            ),
            // Arrow
            Icon(
              isAr
                  ? Icons.arrow_back_ios_rounded
                  : Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.muted,
            ),
          ]),
        ),
      ),
    );
  }
}

// ─── Inspection Details ───────────────────────────────────────────────────────

class InspectionDetailsScreen extends StatelessWidget {
  const InspectionDetailsScreen({super.key, this.inspection});
  final InspectionModel? inspection;

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    final item = inspection;

    return AppScaffold(
      title: isAr ? 'تفاصيل الفحص' : 'Inspection Details',
      subtitle: item?.id ?? (isAr ? 'تفاصيل غير متاحة' : 'Details unavailable'),
      child: ListView(padding: const EdgeInsets.all(18), children: [
        // ── Image placeholder ─────────────────────────────────────────
        Container(
          height: 180,
          decoration: BoxDecoration(
              color: AppColors.mint, borderRadius: BorderRadius.circular(20)),
          child: Center(
            child: item?.imageUrl != null
                ? Image.network(
                    item!.imageUrl!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        size: 60,
                        color: AppColors.muted),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.image_outlined,
                          size: 56, color: AppColors.primary),
                      const SizedBox(height: 8),
                      Text(
                        isAr ? 'لا توجد صورة محفوظة' : 'No stored image',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 20),

        // ── Details ───────────────────────────────────────────────────
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _DetailRow(
                label: isAr ? 'رقم الفحص' : 'Inspection ID',
                value: item?.id ?? '—',
              ),
              _DetailRow(
                label: isAr ? 'نوع المنتج' : 'Product Type',
                value: _productName(item?.productType ?? '', isAr: isAr),
              ),
              _DetailRow(
                label: isAr ? 'دفعة الإنتاج' : 'Production Batch',
                value: item?.batchId ?? (isAr ? 'بدون دفعة' : 'No batch'),
              ),
              _DetailRow(
                label: isAr ? 'تاريخ الفحص' : 'Inspection Date',
                value: item?.createdAt == null
                    ? '—'
                    : _formatDate(item!.createdAt!, isAr),
              ),
              _DetailRow(
                label: isAr ? 'تصنيف النموذج' : 'Model Classification',
                value: _className(item?.predictedClass, isAr: isAr),
              ),
              _DetailRow(
                label: isAr ? 'ثقة النموذج' : 'Model Confidence',
                value: item?.confidence == null
                    ? '—'
                    : '${(item!.confidence! * 100).toStringAsFixed(1)}%',
                valueColor: item?.confidence == null
                    ? null
                    : item!.confidence! < 0.60
                        ? AppColors.danger
                        : item.confidence! < 0.75
                            ? AppColors.warning
                            : AppColors.primary,
              ),
              if (item?.defectType != null)
                _DetailRow(
                  label: isAr ? 'نوع العيب' : 'Defect Type',
                  value: _defectLabel(item!.defectType!, isAr: isAr),
                  valueColor: AppColors.danger,
                ),
              if (item?.sizeCategory != null)
                _DetailRow(
                  label: isAr ? 'فئة الحجم' : 'Size Category',
                  value: _sizeLabel(item!.sizeCategory!, isAr: isAr),
                ),
              if (item?.modelVersion != null)
                _DetailRow(
                  label: isAr ? 'إصدار النموذج' : 'Model Version',
                  value: item!.modelVersion!,
                ),
              if (item?.lineId != null)
                _DetailRow(
                  label: isAr ? 'خط الإنتاج' : 'Production Line',
                  value: '${item!.lineId}',
                ),
              _DetailRow(
                label: isAr ? 'حالة المراجعة' : 'Review Status',
                value: _reviewStatusLabel(item?.reviewStatus, isAr: isAr),
              ),
              _DetailRow(
                label: isAr ? 'القرار البشري' : 'Human Decision',
                value: item?.humanDecision == null
                    ? (isAr ? 'لا يوجد' : 'None')
                    : item!.humanDecision == 'accepted'
                        ? (isAr ? 'قبول' : 'Accepted')
                        : (isAr ? 'رفض' : 'Rejected'),
                valueColor: item?.humanDecision == 'accepted'
                    ? AppColors.primary
                    : item?.humanDecision == 'rejected'
                        ? AppColors.danger
                        : null,
              ),
            ]),
          ),
        ),
        const SizedBox(height: 14),

        // ── Principle note ────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.warningBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            isAr
                ? 'تنبؤ النموذج منفصل عن القرار البشري النهائي. ثقة النموذج ليست احتمال سلامة الغذاء. الرفض البشري لا ينشئ تلقائيًا سجل هالك.'
                : 'Model prediction is separate from the final human decision. Confidence is not a food safety probability. Human rejection does not auto-create a waste record.',
            style: const TextStyle(
                color: AppColors.warning, height: 1.5, fontSize: 12),
          ),
        ),
        const SizedBox(height: 16),

        if (item != null && item.reviewRequired)
          ElevatedButton.icon(
            onPressed: () => context.push('/quality/review', extra: item),
            icon: const Icon(Icons.rate_review_outlined),
            label: Text(isAr ? 'فتح تفاصيل المراجعة' : 'Open Review Details'),
          ),
      ]),
    );
  }

  String _formatDate(DateTime date, bool isAr) {
    final d = date.toLocal();
    if (isAr) {
      return '${d.day}/${d.month}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  String _reviewStatusLabel(String? status, {bool isAr = true}) =>
      switch (status) {
        'pending_review' => isAr ? 'مراجعة معلقة' : 'Pending Review',
        'not_required' => isAr ? 'لا مراجعة مطلوبة' : 'No Review Required',
        'accepted' => isAr ? 'تمت المراجعة — مقبول' : 'Reviewed — Accepted',
        'rejected' => isAr ? 'تمت المراجعة — مرفوض' : 'Reviewed — Rejected',
        _ => status ?? '—',
      };
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.valueColor});
  final String label, value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Expanded(
              flex: 2,
              child: Text(label,
                  style:
                      const TextStyle(color: AppColors.muted, fontSize: 12))),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: valueColor, fontSize: 13),
            ),
          ),
        ]),
      );
}

// ─── Shared helpers ───────────────────────────────────────────────────────────

String _productName(String code, {bool isAr = true}) =>
    switch (code.toLowerCase()) {
      'potato' || 'بطاطس' => isAr ? 'بطاطس' : 'Potato',
      'orange' || 'برتقال' => isAr ? 'برتقال' : 'Orange',
      'tomato' || 'طماطم' => isAr ? 'طماطم' : 'Tomato',
      'apple' || 'تفاح' => isAr ? 'تفاح' : 'Apple',
      _ => code.isEmpty ? '—' : code,
    };

String _className(String? value, {bool isAr = true}) => switch (value) {
      'fresh_healthy' => isAr ? 'سليم ظاهريًا' : 'Visually Healthy',
      'suspected_spoilage' =>
        isAr ? 'اشتباه تلف — يحتاج مراجعة' : 'Suspected Spoilage',
      'uncertain' => isAr ? 'نتيجة غير حاسمة' : 'Uncertain Result',
      null => isAr ? 'بانتظار النتيجة' : 'Result Pending',
      _ => value,
    };

// Backend v1.0 defect_type enum: rotten / bruised / mold / cankered /
// blackspotted / unripe. Unknown values render raw and are never sent back
// to the ingest API.
String _defectLabel(String value, {bool isAr = true}) =>
    switch (value.toLowerCase()) {
      'rotten' => isAr ? 'متعفن' : 'Rotten',
      'bruised' => isAr ? 'مرضوض' : 'Bruised',
      'mold' => isAr ? 'عفن فطري' : 'Mold',
      'cankered' => isAr ? 'تقرحات' : 'Cankered',
      'blackspotted' => isAr ? 'نقاط سوداء' : 'Blackspotted',
      'unripe' => isAr ? 'غير ناضج' : 'Unripe',
      _ => value,
    };

// Backend v1.0 size_category enum: small / medium / large.
String _sizeLabel(String value, {bool isAr = true}) =>
    switch (value.toLowerCase()) {
      'small' => isAr ? 'صغير' : 'Small',
      'medium' => isAr ? 'متوسط' : 'Medium',
      'large' => isAr ? 'كبير' : 'Large',
      _ => value,
    };

IconData _productIcon(String code) => switch (code.toLowerCase()) {
      'potato' => Icons.eco_rounded,
      'orange' => Icons.circle_outlined,
      'tomato' => Icons.fiber_manual_record_rounded,
      'apple' => Icons.apple_rounded,
      _ => Icons.inventory_2_outlined,
    };
