import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/websocket_live_feed_service.dart';
import '../../../core/storage/session_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_preferences.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/section_title.dart';
import '../../../core/widgets/stat_card.dart';
import '../../inspection/data/inspection_model.dart';
import 'quality_review_view_model.dart';

// ─── Pending Reviews ──────────────────────────────────────────────────────────

class PendingReviewsScreen extends StatefulWidget {
  const PendingReviewsScreen({super.key});

  @override
  State<PendingReviewsScreen> createState() => _PendingReviewsScreenState();
}

class _PendingReviewsScreenState extends State<PendingReviewsScreen> {
  StreamSubscription<InspectionModel>? _liveSub;
  WebSocketLiveFeedService? _liveService;
  bool _liveStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<QualityReviewViewModel>().loadPending();
        _startLiveFeed();
      }
    });
  }

  Future<void> _startLiveFeed() async {
    if (_liveStarted ||
        AppConfig.useMockData ||
        !AppConfig.hasConfiguredApiUrl) {
      return;
    }
    _liveStarted = true;
    _liveService = context.read<WebSocketLiveFeedService>();
    final facility = await context.read<SessionStorage>().readFacility();
    if (!mounted) return;
    final live = _liveService!;
    _liveSub = live.inspections.listen((item) {
      if (item.reviewRequired && mounted) {
        context.read<QualityReviewViewModel>().loadPending(silent: true);
      }
    });
    await live.connect(facilityId: facility?.trim().isNotEmpty == true
        ? facility!.trim()
        : 'default');
  }

  @override
  void dispose() {
    _liveSub?.cancel();
    _liveService?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<QualityReviewViewModel>();
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return AppScaffold(
      title: isAr ? 'المراجعات المعلقة' : 'Pending Reviews',
      subtitle: isAr
          ? 'راجع الحالات واتخذ القرار البشري المناسب'
          : 'Review cases and make the appropriate human decision',
      child: RefreshIndicator(
        onRefresh: () => vm.loadPending(),
        child: ListView(padding: const EdgeInsets.all(18), children: [
          if (vm.isDemo) _DemoNotice(isAr: isAr),

          // ── Stats ──────────────────────────────────────────────────
          Row(children: [
            Expanded(
              child: StatCard(
                label: isAr ? 'بانتظار المراجعة' : 'Pending Review',
                value: '${vm.pending.length}',
                icon: Icons.pending_actions_rounded,
                tint: AppColors.warningBg,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: isAr ? 'أولوية عالية' : 'High Priority',
                value:
                    '${vm.pending.where((e) => (e.confidence ?? 1) < .70).length}',
                icon: Icons.priority_high_rounded,
                tint: AppColors.dangerBg,
              ),
            ),
          ]),
          const SizedBox(height: 18),

          // ── Guide box ──────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline,
                  color: AppColors.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isAr
                      ? 'ثقة النموذج ليست قرار القبول أو الرفض. القرار النهائي مسؤوليتك أنت كمراجع.'
                      : 'Model confidence is not an accept/reject decision. The final decision is yours as reviewer.',
                  style: const TextStyle(
                      color: AppColors.primaryDark, fontSize: 12, height: 1.4),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 18),

          if (vm.isLoading && vm.pending.isEmpty)
            const Padding(
              padding: EdgeInsets.all(36),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (vm.error != null && vm.pending.isEmpty)
            _ErrorPanel(
              message: vm.error!,
              onRetry: vm.loadPending,
              isAr: isAr,
            )
          else if (vm.pending.isEmpty)
            _EmptyPanel(
              icon: Icons.check_circle_outline_rounded,
              message: isAr
                  ? 'لا توجد حالات معلقة حاليًا.\nرائع! كل المراجعات مكتملة.'
                  : 'No pending cases at the moment.\nGreat! All reviews are done.',
              color: AppColors.primary,
            )
          else ...[
            SectionTitle(
              isAr ? 'الحالات المعلقة' : 'Pending Cases',
              icon: Icons.rate_review_rounded,
            ),
            const SizedBox(height: 10),
            ...vm.pending.map((item) => _ReviewCard(item: item, isAr: isAr)),
          ],
        ]),
      ),
    );
  }
}

// ─── Review Card ──────────────────────────────────────────────────────────────

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.item, required this.isAr});
  final InspectionModel item;
  final bool isAr;

  Color get _confidenceColor {
    final c = item.confidence ?? 0;
    if (c < 0.60) return AppColors.danger;
    if (c < 0.75) return AppColors.warning;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push('/quality/review', extra: item),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              // Confidence badge
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: _confidenceColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: _confidenceColor.withValues(alpha: 0.3)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${((item.confidence ?? 0) * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: _confidenceColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      isAr ? 'ثقة' : 'conf',
                      style: TextStyle(
                        color: _confidenceColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text(item.id,
                          style: const TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 14)),
                      const SizedBox(width: 8),
                      _ProductBadge(product: item.productType, isAr: isAr),
                    ]),
                    const SizedBox(height: 4),
                    Text(
                      '${isAr ? 'الدفعة:' : 'Batch:'} ${item.batchId ?? '—'}',
                      style:
                          const TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _confidenceColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _className(item.predictedClass, isAr: isAr),
                        style: TextStyle(
                          color: _confidenceColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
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

class _ProductBadge extends StatelessWidget {
  const _ProductBadge({required this.product, required this.isAr});
  final String product;
  final bool isAr;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          _productName(product, isAr: isAr),
          style: const TextStyle(
              fontSize: 10,
              color: AppColors.primary,
              fontWeight: FontWeight.w700),
        ),
      );
}

// ─── Review Details ───────────────────────────────────────────────────────────

class ReviewDetailsScreen extends StatefulWidget {
  const ReviewDetailsScreen({super.key, this.inspection});
  final InspectionModel? inspection;

  @override
  State<ReviewDetailsScreen> createState() => _ReviewDetailsScreenState();
}

class _ReviewDetailsScreenState extends State<ReviewDetailsScreen> {
  String? _decision;
  final _notes = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<QualityReviewViewModel>();
    final item = widget.inspection;
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return AppScaffold(
      title: isAr ? 'مراجعة الجودة' : 'Quality Review',
      subtitle: item == null
          ? (isAr ? 'تفاصيل الحالة' : 'Case Details')
          : '${item.id} · ${isAr ? 'الدفعة' : 'Batch'} ${item.batchId ?? '—'}',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        if (vm.isDemo) _DemoNotice(isAr: isAr),

        // ── Core principle ─────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: AppColors.primary.withValues(alpha: 0.3))),
          child: Row(children: [
            const Icon(Icons.gavel_rounded, size: 22, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isAr
                    ? 'القرار النهائي مسؤولية المراجع. ثقة النموذج ليست احتمالًا مباشرًا لسلامة الغذاء.'
                    : 'The final decision is the reviewer\'s responsibility. Model confidence is not a food safety probability.',
                style: const TextStyle(
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppColors.primaryDark),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),

        // ── Model result ───────────────────────────────────────────────
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(isAr ? 'نتيجة النموذج' : 'Model Result'),
                const SizedBox(height: 14),
                _ResultRow(
                  label: isAr ? 'رقم الفحص' : 'Inspection ID',
                  value:
                      item?.id ?? (isAr ? 'لم يتم تحديد فحص' : 'No inspection'),
                ),
                _ResultRow(
                  label: isAr ? 'نوع المنتج' : 'Product Type',
                  value:
                      _productName(item?.productType ?? 'unknown', isAr: isAr),
                ),
                _ResultRow(
                  label: isAr ? 'تصنيف النموذج' : 'Model Classification',
                  value: _className(item?.predictedClass, isAr: isAr),
                  bold: true,
                ),
                _ResultRow(
                  label: isAr ? 'ثقة النموذج' : 'Model Confidence',
                  value: item?.confidence == null
                      ? '—'
                      : '${(item!.confidence! * 100).toStringAsFixed(1)}%',
                  valueColor: item != null
                      ? (item.confidence ?? 1) < 0.60
                          ? AppColors.danger
                          : (item.confidence ?? 1) < 0.75
                              ? AppColors.warning
                              : AppColors.success
                      : null,
                ),
                _ResultRow(
                  label: isAr ? 'الدفعة' : 'Batch',
                  value: item?.batchId ?? '—',
                ),

                // Confidence visual bar
                if (item?.confidence != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: item!.confidence,
                      minHeight: 8,
                      backgroundColor: AppColors.border,
                      valueColor: AlwaysStoppedAnimation(
                        item.confidence! < 0.60
                            ? AppColors.danger
                            : item.confidence! < 0.75
                                ? AppColors.warning
                                : AppColors.success,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // ── Decision tiles ─────────────────────────────────────────────
        SectionTitle(
          isAr ? 'قرار المراجع' : 'Reviewer Decision',
          icon: Icons.how_to_vote_outlined,
        ),
        const SizedBox(height: 10),
        _DecisionTile(
          label: isAr ? 'قبول المنتج' : 'Accept Product',
          subtitle: isAr
              ? 'بعد التحقق من معايير الجودة'
              : 'After verifying quality standards',
          value: 'accepted',
          selected: _decision == 'accepted',
          activeColor: AppColors.primary,
          icon: Icons.check_circle_outline_rounded,
          onTap: () => setState(() => _decision = 'accepted'),
        ),
        _DecisionTile(
          label: isAr ? 'رفض المنتج' : 'Reject Product',
          subtitle: isAr
              ? 'بعد تأكيد عدم المطابقة للمعايير'
              : 'After confirming non-compliance',
          value: 'rejected',
          selected: _decision == 'rejected',
          activeColor: AppColors.danger,
          icon: Icons.cancel_outlined,
          onTap: () => setState(() => _decision = 'rejected'),
        ),

        // Reject warning
        if (_decision == 'rejected')
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              isAr
                  ? 'تذكير: قرار الرفض لا يُنشئ تلقائيًا سجل هالك. الهالك يُسجَّل من سجلات التشغيل الفعلية.'
                  : 'Reminder: rejection does not auto-create a waste record. Waste is recorded from operational logs.',
              style: const TextStyle(
                  color: AppColors.warning, fontSize: 11, height: 1.5),
            ),
          ),

        const SizedBox(height: 10),
        TextField(
          controller: _notes,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: isAr ? 'ملاحظات المراجعة' : 'Review Notes',
            hintText: isAr
                ? 'اكتب سبب القرار أو ملاحظات إضافية (اختياري)'
                : 'Write reason for your decision (optional)',
            alignLabelWithHint: true,
            prefixIcon: const Padding(
              padding: EdgeInsets.only(bottom: 48),
              child: Icon(Icons.edit_note_rounded),
            ),
          ),
        ),

        if (vm.error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(vm.error!,
                  style: const TextStyle(color: AppColors.danger)),
            ),
          ),
        const SizedBox(height: 20),

        // ── Submit ─────────────────────────────────────────────────────
        FilledButton.icon(
          onPressed: item == null || _decision == null || vm.isSubmitting
              ? null
              : () => _submitDecision(context, vm, item, isAr),
          icon: vm.isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.gavel_rounded),
          label: Text(
            vm.isSubmitting
                ? (isAr ? 'جارٍ حفظ القرار...' : 'Saving...')
                : (isAr ? 'اعتماد القرار' : 'Confirm Decision'),
          ),
        ),
      ]),
    );
  }

  Future<void> _submitDecision(
    BuildContext context,
    QualityReviewViewModel vm,
    InspectionModel item,
    bool isAr,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(isAr ? 'تأكيد القرار' : 'Confirm Decision'),
        content: Text(
          _decision == 'accepted'
              ? (isAr
                  ? 'هل تؤكد قبول هذه العينة بعد المراجعة؟'
                  : 'Confirm accepting this sample after review?')
              : (isAr
                  ? 'هل تؤكد رفض هذه العينة بعد المراجعة؟'
                  : 'Confirm rejecting this sample after review?'),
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
    if (ok != true || !context.mounted) return;
    final saved = await context.read<QualityReviewViewModel>().decide(
          inspectionId: item.id,
          decision: _decision!,
          notes: _notes.text,
        );
    if (!context.mounted) return;
    if (saved) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(isAr
            ? 'تم حفظ قرار المراجعة بنجاح.'
            : 'Review decision saved successfully.'),
      ));
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          context.read<QualityReviewViewModel>().error ??
              (isAr ? 'فشل حفظ القرار' : 'Failed to save decision'),
        ),
        backgroundColor: AppColors.danger,
      ));
    }
  }
}

// ─── Review History ───────────────────────────────────────────────────────────

class ReviewHistoryScreen extends StatelessWidget {
  const ReviewHistoryScreen({super.key});

  static final _mockData = [
    ('FG-1047', 'orange', 'B-2026-104', 'accepted', 0.92, '15 نوف 2026'),
    ('FG-1045', 'potato', 'B-2026-103', 'rejected', 0.69, '15 نوف 2026'),
    ('FG-1041', 'tomato', 'B-2026-103', 'accepted', 0.87, '14 نوف 2026'),
    ('FG-1038', 'orange', 'B-2026-102', 'accepted', 0.91, '14 نوف 2026'),
    ('FG-1036', 'apple', 'B-2026-102', 'rejected', 0.57, '14 نوف 2026'),
    ('FG-1033', 'potato', 'B-2026-101', 'accepted', 0.96, '13 نوف 2026'),
    ('FG-1030', 'tomato', 'B-2026-101', 'accepted', 0.88, '13 نوف 2026'),
    ('FG-1027', 'orange', 'B-2026-100', 'rejected', 0.63, '12 نوف 2026'),
    ('FG-1024', 'potato', 'B-2026-100', 'accepted', 0.97, '12 نوف 2026'),
    ('FG-1021', 'apple', 'B-2026-099', 'accepted', 0.94, '11 نوف 2026'),
    ('FG-1018', 'tomato', 'B-2026-099', 'rejected', 0.68, '11 نوف 2026'),
    ('FG-1015', 'orange', 'B-2026-098', 'accepted', 0.89, '10 نوف 2026'),
  ];

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    final accepted = _mockData.where((e) => e.$4 == 'accepted').length;
    final rejected = _mockData.where((e) => e.$4 == 'rejected').length;

    return AppScaffold(
      title: isAr ? 'سجل المراجعات' : 'Review History',
      subtitle: isAr ? 'القرارات البشرية السابقة' : 'Past human decisions',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _DemoNotice(isAr: isAr),

        // ── Summary stats ─────────────────────────────────────────────
        Row(children: [
          Expanded(
            child: StatCard(
              label: isAr ? 'إجمالي القرارات' : 'Total Decisions',
              value: '${_mockData.length}',
              icon: Icons.how_to_vote_outlined,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatCard(
              label: isAr ? 'مقبول' : 'Accepted',
              value: '$accepted',
              icon: Icons.check_circle_outline,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatCard(
              label: isAr ? 'مرفوض' : 'Rejected',
              value: '$rejected',
              icon: Icons.cancel_outlined,
              tint: AppColors.dangerBg,
            ),
          ),
        ]),
        const SizedBox(height: 16),

        // ── Rejection rate ────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.dangerBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            const Icon(Icons.bar_chart_rounded,
                color: AppColors.danger, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'معدل الرفض البشري' : 'Human Rejection Rate',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, color: AppColors.danger),
                    ),
                    Text(
                      '${(rejected / _mockData.length * 100).toStringAsFixed(0)}% — ${isAr ? 'من إجمالي القرارات البشرية فقط' : 'of human decisions only'}',
                      style: const TextStyle(
                          color: AppColors.danger, fontSize: 12, height: 1.4),
                    ),
                  ]),
            ),
            Text(
              '${(rejected / _mockData.length * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  color: AppColors.danger),
            ),
          ]),
        ),
        const SizedBox(height: 16),

        SectionTitle(
          isAr ? 'سجل القرارات' : 'Decision Log',
          icon: Icons.history_edu_rounded,
        ),
        const SizedBox(height: 10),

        ..._mockData.map((row) {
          final isAccepted = row.$4 == 'accepted';
          final conf = row.$5;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isAccepted
                        ? AppColors.primaryLight
                        : AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isAccepted
                        ? Icons.check_circle_outline
                        : Icons.cancel_outlined,
                    color: isAccepted ? AppColors.success : AppColors.danger,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${isAr ? 'فحص' : 'Inspection'} #${row.$1}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        Text(
                          '${_productName(row.$2, isAr: isAr)} · ${row.$3}',
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 11),
                        ),
                      ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isAccepted
                          ? AppColors.primaryLight
                          : AppColors.dangerBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isAccepted
                          ? (isAr ? 'مقبول' : 'Accepted')
                          : (isAr ? 'مرفوض' : 'Rejected'),
                      style: TextStyle(
                        color:
                            isAccepted ? AppColors.success : AppColors.danger,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${isAr ? 'ثقة:' : 'Conf:'} ${(conf * 100).toStringAsFixed(0)}%',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 10),
                  ),
                  Text(
                    row.$6,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 10),
                  ),
                ]),
              ]),
            ),
          );
        }),
      ]),
    );
  }
}

// ─── Quality Alerts ───────────────────────────────────────────────────────────

class QualityAlertsScreen extends StatefulWidget {
  const QualityAlertsScreen({super.key});

  @override
  State<QualityAlertsScreen> createState() => _QualityAlertsScreenState();
}

class _QualityAlertsScreenState extends State<QualityAlertsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<QualityReviewViewModel>().loadAlerts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<QualityReviewViewModel>();
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return AppScaffold(
      title: isAr ? 'تنبيهات الجودة' : 'Quality Alerts',
      subtitle:
          isAr ? 'الحالات التي تحتاج متابعة' : 'Cases requiring attention',
      child: RefreshIndicator(
        onRefresh: vm.loadAlerts,
        child: ListView(padding: const EdgeInsets.all(18), children: [
          if (vm.isDemo) _DemoNotice(isAr: isAr),
          if (vm.isLoading && vm.alertItems.isEmpty)
            const Padding(
              padding: EdgeInsets.all(36),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (vm.error != null && vm.alertItems.isEmpty)
            _ErrorPanel(message: vm.error!, onRetry: vm.loadAlerts, isAr: isAr)
          else if (vm.alertItems.isEmpty)
            _EmptyPanel(
              icon: Icons.notifications_none_rounded,
              message: isAr
                  ? 'لا توجد تنبيهات جديدة.\nجميع الحالات مستقرة.'
                  : 'No new alerts.\nAll cases are stable.',
              color: AppColors.primary,
            )
          else ...[
            // ── Summary row ────────────────────────────────────────
            Row(children: [
              Expanded(
                child: StatCard(
                  label: isAr ? 'تنبيهات عاجلة' : 'Critical',
                  value:
                      '${vm.alertItems.where((a) => a.severity == 'critical').length}',
                  icon: Icons.error_outline_rounded,
                  tint: AppColors.dangerBg,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: isAr ? 'تحذيرات' : 'Warnings',
                  value:
                      '${vm.alertItems.where((a) => a.severity == 'warning').length}',
                  icon: Icons.notifications_active_outlined,
                  tint: AppColors.warningBg,
                ),
              ),
            ]),
            const SizedBox(height: 16),

            SectionTitle(
              isAr ? 'قائمة التنبيهات' : 'Alert List',
              icon: Icons.list_alt_rounded,
            ),
            const SizedBox(height: 10),

            ...vm.alertItems.map((alert) {
              final critical = alert.severity == 'critical';
              final accentColor =
                  critical ? AppColors.danger : AppColors.warning;
              final bgColor =
                  critical ? AppColors.dangerBg : AppColors.warningBg;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: accentColor.withValues(alpha: 0.35)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              critical
                                  ? Icons.error_rounded
                                  : Icons.notifications_active_rounded,
                              color: accentColor,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              alert.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: accentColor,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              critical
                                  ? (isAr ? 'عاجل' : 'Critical')
                                  : (isAr ? 'تنبيه' : 'Warning'),
                              style: TextStyle(
                                  color: accentColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10),
                            ),
                          ),
                          if (alert.isRead) ...[
                            const SizedBox(width: 6),
                            Icon(Icons.done_all,
                                color: accentColor.withValues(alpha: 0.5),
                                size: 16),
                          ],
                        ]),
                        const SizedBox(height: 10),
                        Text(
                          alert.description,
                          style: TextStyle(
                              color: accentColor, fontSize: 13, height: 1.5),
                        ),
                        const SizedBox(height: 8),
                        Row(children: [
                          Icon(Icons.qr_code_2_rounded,
                              size: 14,
                              color: accentColor.withValues(alpha: 0.7)),
                          const SizedBox(width: 4),
                          Text(
                            '${isAr ? 'الفحص' : 'Inspection'} ${alert.inspectionId} · ${isAr ? 'الدفعة' : 'Batch'} ${alert.batchId}',
                            style: TextStyle(
                                color: accentColor.withValues(alpha: 0.80),
                                fontSize: 11),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.end,
                            children: [
                              if (!alert.isRead)
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final ok = await context
                                        .read<QualityReviewViewModel>()
                                        .markRead(alert.id);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(SnackBar(
                                      content: Text(ok
                                          ? (isAr
                                              ? 'تم تحديد التنبيه كمقروء.'
                                              : 'Alert marked as read.')
                                          : (isAr
                                              ? 'تعذر تحديث التنبيه.'
                                              : 'Could not update the alert.')),
                                    ));
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: accentColor,
                                    side: BorderSide(
                                        color:
                                            accentColor.withValues(alpha: 0.6)),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon:
                                      const Icon(Icons.done_rounded, size: 14),
                                  label: Text(
                                    isAr ? 'تحديد كمقروء' : 'Mark as read',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  final matches = vm.pending
                                      .where((e) => e.id == alert.inspectionId);
                                  if (matches.isEmpty) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(SnackBar(
                                      content: Text(isAr
                                          ? 'حمّل قائمة المراجعات أولًا.'
                                          : 'Load the review list first.'),
                                    ));
                                    return;
                                  }
                                  context.push('/quality/review',
                                      extra: matches.first);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: accentColor,
                                  side: BorderSide(color: accentColor),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(Icons.open_in_new_rounded,
                                    size: 14),
                                label: Text(
                                  isAr ? 'فتح للمراجعة' : 'Open for Review',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ]),
                ),
              );
            }),
          ],
        ]),
      ),
    );
  }
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _DemoNotice extends StatelessWidget {
  const _DemoNotice({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
            color: AppColors.warningBg,
            borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          const Icon(Icons.science_outlined,
              color: AppColors.warning, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isAr
                  ? 'وضع تجريبي: البيانات توضيحية وليست سجلات تشغيلية.'
                  : 'Demo mode: data is illustrative, not operational records.',
              style: const TextStyle(
                  color: AppColors.warning, fontSize: 11, height: 1.4),
            ),
          ),
        ]),
      );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({
    required this.message,
    required this.onRetry,
    required this.isAr,
  });
  final String message;
  final Future<void> Function() onRetry;
  final bool isAr;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(children: [
          Row(children: [
            const Icon(Icons.error_outline, color: AppColors.danger),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message,
                  style: const TextStyle(color: AppColors.danger)),
            ),
          ]),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
            ),
            icon: const Icon(Icons.refresh),
            label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ]),
      );
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.message,
    required this.color,
  });
  final IconData icon;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(36),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: color.withValues(alpha: 0.5)),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, height: 1.6),
            ),
          ]),
        ),
      );
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });
  final String label, value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              fontSize: 12,
              color: valueColor,
            ),
          ),
        ]),
      );
}

class _DecisionTile extends StatelessWidget {
  const _DecisionTile({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.selected,
    required this.activeColor,
    required this.icon,
    required this.onTap,
  });
  final String label, subtitle, value;
  final bool selected;
  final Color activeColor;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? activeColor : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected
                      ? activeColor
                      : activeColor.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  selected ? Icons.check : icon,
                  color: selected ? Colors.white : activeColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected ? activeColor : null,
                        )),
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
            ]),
          ),
        ),
      );
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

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
      'suspected_spoilage' => isAr ? 'اشتباه تلف' : 'Suspected Spoilage',
      'uncertain' => isAr ? 'نتيجة غير حاسمة' : 'Uncertain Result',
      null => isAr ? 'بانتظار النتيجة' : 'Result Pending',
      _ => value,
    };
