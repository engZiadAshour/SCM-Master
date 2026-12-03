import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_preferences.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/section_title.dart';
import '../../../core/widgets/stat_card.dart';
import '../../quality/presentation/batch_details_view_model.dart';
import '../widgets/production_bar_chart_widget.dart';
import 'executive_view_models.dart';

// ─── Shared helpers ───────────────────────────────────────────────────────────

class _DemoBanner extends StatelessWidget {
  const _DemoBanner({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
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
                  ? 'وضع تجريبي: هذه أرقام توضيحية وليست بيانات مالية فعلية.'
                  : 'Demo mode: these are illustrative figures, not real financial data.',
              style: const TextStyle(
                  color: AppColors.warning, fontSize: 11, height: 1.4),
            ),
          ),
        ]),
      );
}

// ─── Production Report ────────────────────────────────────────────────────────

class ProductionReportScreen extends StatelessWidget {
  const ProductionReportScreen({super.key});

  static const _batches = [
    ('B-2026-107', 'potato', 'A', 2100),
    ('B-2026-106', 'orange', 'B', 1900),
    ('B-2026-105', 'tomato', 'A', 1800),
    ('B-2026-104', 'apple', 'C', 2000),
    ('B-2026-103', 'potato', 'B', 1600),
    ('B-2026-102', 'orange', 'A', 1700),
    ('B-2026-101', 'tomato', 'C', 1400),
  ];

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    return AppScaffold(
      title: isAr ? 'تقرير الإنتاج' : 'Production Report',
      subtitle: isAr
          ? 'نظرة عامة على دفعات الإنتاج'
          : 'Overview of production batches',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _DemoBanner(isAr: isAr),

        // ── KPI row ───────────────────────────────────────────────────
        Row(children: [
          Expanded(
            child: StatCard(
              label: isAr ? 'إنتاج مسجل' : 'Recorded Production',
              value: isAr ? '84 طن' : '84 tons',
              icon: Icons.inventory_2_rounded,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatCard(
              label: isAr ? 'دفعات نشطة' : 'Active Batches',
              value: '${_batches.length}',
              icon: Icons.layers_rounded,
            ),
          ),
        ]),
        const SizedBox(height: 18),

        // ── Bar chart ─────────────────────────────────────────────────
        ProductionBarChartWidget(
          values: _batches.map((b) => b.$4.toDouble()).toList(),
          labels: _batches.map((b) => b.$1.substring(8)).toList(),
          isAr: isAr,
        ),
        const SizedBox(height: 20),
        SectionTitle(
          isAr ? 'دفعات الإنتاج' : 'Production Batches',
          icon: Icons.inventory_2_outlined,
        ),
        const SizedBox(height: 10),

        ..._batches.map((b) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () => context.push('/management/batch?batchId=${b.$1}'),
                leading: CircleAvatar(
                  backgroundColor: AppColors.primaryLight,
                  child: Icon(
                    _productIcon(b.$2),
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                title: Text(b.$1,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${_productLabel(b.$2, isAr)} · '
                  '${isAr ? 'خط' : 'Line'} ${b.$3} · '
                  '${b.$4} ${isAr ? 'كجم' : 'kg'}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${b.$4} ${isAr ? 'كجم' : 'kg'}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            )),
      ]),
    );
  }
}

// ─── Quality Analytics ────────────────────────────────────────────────────────

class QualityAnalyticsScreen extends StatefulWidget {
  const QualityAnalyticsScreen({super.key});

  @override
  State<QualityAnalyticsScreen> createState() => _QualityAnalyticsScreenState();
}

class _QualityAnalyticsScreenState extends State<QualityAnalyticsScreen> {
  String _period = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isAr = context.read<AppPreferences>().locale.languageCode == 'ar';
    if (_period.isEmpty) _period = isAr ? 'آخر 7 أيام' : 'Last 7 Days';
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    final periods = isAr
        ? ['آخر 7 أيام', 'آخر 30 يومًا', 'هذا الشهر']
        : ['Last 7 Days', 'Last 30 Days', 'This Month'];

    return AppScaffold(
      title: isAr ? 'تحليلات الجودة' : 'Quality Analytics',
      subtitle: isAr
          ? 'المؤشرات التجميعية للفترة المحددة'
          : 'Aggregate indicators for the selected period',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _DemoBanner(isAr: isAr),

        // ── Period selector ───────────────────────────────────────────
        InputDecorator(
          decoration: InputDecoration(
            labelText: isAr ? 'الفترة الزمنية' : 'Time Period',
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: periods.contains(_period) ? _period : periods.first,
              isExpanded: true,
              items: periods
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (v) => setState(() => _period = v ?? periods.first),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // ── KPI grid ──────────────────────────────────────────────────
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.2,
          children: [
            StatCard(
              label: isAr ? 'إجمالي الفحوصات' : 'Total Inspections',
              value: '1,248',
              icon: Icons.fact_check_outlined,
            ),
            StatCard(
              label: isAr ? 'مقبول' : 'Accepted',
              value: '1,164',
              icon: Icons.check_circle_outline,
            ),
            StatCard(
              label: isAr ? 'مرفوض بشريًا' : 'Human Rejected',
              value: '42',
              icon: Icons.cancel_outlined,
              tint: AppColors.dangerBg,
            ),
            StatCard(
              label: isAr ? 'بانتظار المراجعة' : 'Pending Review',
              value: '5',
              icon: Icons.pending_actions,
              tint: AppColors.warningBg,
            ),
          ],
        ),
        const SizedBox(height: 22),

        SectionTitle(
          isAr ? 'توزيع الحالات' : 'Case Distribution',
          icon: Icons.pie_chart_outline_rounded,
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 22, 12, 16),
            child: SizedBox(
              height: 240,
              child: Row(children: [
                Expanded(
                  child: PieChart(PieChartData(
                    sections: [
                      PieChartSectionData(
                        value: 93.3,
                        color: AppColors.primary,
                        title: '93.3%',
                        radius: 80,
                        titleStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12),
                      ),
                      PieChartSectionData(
                        value: 3.4,
                        color: AppColors.danger,
                        title: '3.4%',
                        radius: 80,
                        titleStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 11),
                      ),
                      PieChartSectionData(
                        value: 0.4,
                        color: AppColors.warning,
                        title: '0.4%',
                        radius: 80,
                        titleStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 11),
                      ),
                    ],
                    sectionsSpace: 3,
                    centerSpaceRadius: 0,
                  )),
                ),
                const SizedBox(width: 16),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Legend(
                        color: AppColors.primary,
                        label: isAr ? 'مقبول' : 'Accepted',
                        value: '1,164'),
                    const SizedBox(height: 10),
                    _Legend(
                        color: AppColors.danger,
                        label: isAr ? 'مرفوض' : 'Rejected',
                        value: '42'),
                    const SizedBox(height: 10),
                    _Legend(
                        color: AppColors.warning,
                        label: isAr ? 'مراجعة' : 'Review',
                        value: '5'),
                  ],
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          isAr
              ? 'القيم المعروضة تجريبية؛ يجب اعتماد تعريفات المؤشرات والوحدات من فريق الـ API.'
              : 'Displayed values are demo data; indicator definitions must be agreed with the API team.',
          style: const TextStyle(
              color: AppColors.muted, fontSize: 11, height: 1.5),
        ),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(
      {required this.color, required this.label, required this.value});
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 12,
            height: 12,
            color: color,
            margin: const EdgeInsets.only(right: 6)),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        ]),
      ]);
}

// ─── Waste Records ────────────────────────────────────────────────────────────

class WasteRecordsScreen extends StatelessWidget {
  const WasteRecordsScreen({super.key});

  static const _records = [
    ('WS-407', 'B-2026-107', 'potato', 55, '15 نوفمبر'),
    ('WS-406', 'B-2026-106', 'orange', 50, '14 نوفمبر'),
    ('WS-405', 'B-2026-105', 'tomato', 60, '14 نوفمبر'),
    ('WS-404', 'B-2026-104', 'apple', 45, '13 نوفمبر'),
    ('WS-403', 'B-2026-103', 'potato', 40, '12 نوفمبر'),
    ('WS-402', 'B-2026-102', 'orange', 70, '11 نوفمبر'),
  ];

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    final totalWaste = _records.fold<int>(0, (sum, r) => sum + r.$4);

    return AppScaffold(
      title: isAr ? 'سجل الهالك' : 'Waste Records',
      subtitle: isAr
          ? 'الكميات المسجلة رسميًا فقط'
          : 'Officially recorded quantities only',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _DemoBanner(isAr: isAr),

        // ── Important notice ──────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            const Icon(Icons.warning_amber_rounded,
                color: AppColors.warning, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isAr
                    ? 'الهالك يُسجل من بيانات التشغيل الفعلية؛ لا يتم اعتباره تلقائيًا من نتيجة AI أو قرار الرفض.'
                    : 'Waste is recorded from actual operational data; it is not automatically inferred from AI results or rejection decisions.',
                style: const TextStyle(
                    color: AppColors.warning, height: 1.5, fontSize: 12),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),

        StatCard(
          label: isAr ? 'إجمالي الهالك المسجل' : 'Total Recorded Waste',
          value: '$totalWaste ${isAr ? 'كجم' : 'kg'}',
          icon: Icons.delete_outline,
          tint: AppColors.warningBg,
        ),
        const SizedBox(height: 18),

        SectionTitle(
          isAr ? 'السجلات' : 'Records',
          icon: Icons.receipt_long_outlined,
        ),
        const SizedBox(height: 10),

        ..._records.map((r) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.warningBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(_productIcon(r.$3),
                      color: AppColors.warning, size: 20),
                ),
                title: Text(
                  '${isAr ? 'سجل هالك' : 'Waste Record'} #${r.$1}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${r.$2} · ${_productLabel(r.$3, isAr)} · ${r.$5}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Text(
                  '${r.$4} ${isAr ? 'كجم' : 'kg'}',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            )),
      ]),
    );
  }
}

// ─── Financial Summary ────────────────────────────────────────────────────────

class FinancialSummaryScreen extends StatefulWidget {
  const FinancialSummaryScreen({super.key});

  @override
  State<FinancialSummaryScreen> createState() => _FinancialSummaryScreenState();
}

class _FinancialSummaryScreenState extends State<FinancialSummaryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ExecutiveAnalyticsViewModel>().refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return Consumer<ExecutiveAnalyticsViewModel>(builder: (context, vm, _) {
      final m = vm.metrics;
      return AppScaffold(
        title: isAr ? 'الملخص المالي' : 'Financial Summary',
        subtitle: isAr
            ? 'القيم حسب السجلات المالية المعتمدة'
            : 'Values based on approved financial records',
        child: RefreshIndicator(
          onRefresh: vm.refresh,
          child: ListView(padding: const EdgeInsets.all(18), children: [
            if (vm.isDemo) _DemoBanner(isAr: isAr),
            if (vm.error != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(vm.error!,
                      style: const TextStyle(color: AppColors.danger)),
                ),
              ),
            if (vm.isLoading && m == null)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              ),

            // ── Net profit hero ─────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'صافي الربح التقديري' : 'Estimated Net Profit',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    m == null
                        ? '—'
                        : '${m.netProfit.toStringAsFixed(0)} ${isAr ? 'ج.م' : 'EGP'}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAr
                        ? 'الإيرادات − إجمالي التكاليف التشغيلية'
                        : 'Revenue − Total Operating Costs',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Revenue / Cost row ──────────────────────────────────
            Row(children: [
              Expanded(
                child: StatCard(
                  label: isAr ? 'الإيرادات' : 'Revenue',
                  value: m == null
                      ? '—'
                      : '${m.revenue.toStringAsFixed(0)} ${isAr ? 'ج.م' : 'EGP'}',
                  icon: Icons.trending_up_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: isAr ? 'التكاليف' : 'Operating Costs',
                  value: m == null
                      ? '—'
                      : '${m.operatingCosts.toStringAsFixed(0)} ${isAr ? 'ج.م' : 'EGP'}',
                  icon: Icons.payments_rounded,
                  tint: AppColors.warningBg,
                ),
              ),
            ]),
            const SizedBox(height: 12),

            if (m != null) ...[
              Row(children: [
                Expanded(
                  child: StatCard(
                    label: isAr ? 'الهدر المسجل' : 'Recorded Waste',
                    value:
                        '${m.actualWasteKg.toStringAsFixed(0)} ${isAr ? 'كجم' : 'kg'}',
                    icon: Icons.delete_outline,
                    tint: AppColors.warningBg,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: isAr ? 'تكلفة الهدر' : 'Waste Cost',
                    value:
                        '${m.wasteLoss.toStringAsFixed(0)} ${isAr ? 'ج.م' : 'EGP'}',
                    icon: Icons.receipt_long_outlined,
                    tint: AppColors.dangerBg,
                  ),
                ),
              ]),
              const SizedBox(height: 12),

              // ── Rejection KPI ─────────────────────────────────────
              Row(children: [
                Expanded(
                  child: StatCard(
                    label: isAr ? 'إجمالي الفحوصات' : 'Total Inspections',
                    value: '${m.totalInspections}',
                    icon: Icons.fact_check_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: isAr ? 'معدل الرفض البشري' : 'Human Rejection Rate',
                    value: '${m.rejectionRate.toStringAsFixed(1)}%',
                    icon: Icons.cancel_outlined,
                    tint: AppColors.dangerBg,
                  ),
                ),
              ]),
            ],
            const SizedBox(height: 16),

            // ── Disclaimer ────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(12)),
              child: Text(
                isAr
                    ? 'لا تُحتسب خسائر مالية من حالات الاشتباه أو الرفض وحدها؛ يعتمد الهدر على السجل الفعلي للمستودع. راجع تعريف إجمالي التكاليف مع فريق الـ API لتجنب احتساب الهدر مرتين.'
                    : 'Financial losses are not calculated from suspicion or rejection alone; waste is based on the actual warehouse log. Align cost definitions with the API team to avoid double-counting waste.',
                style: const TextStyle(
                    color: AppColors.muted, height: 1.5, fontSize: 11),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: vm.refresh,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(isAr ? 'تحديث البيانات' : 'Refresh Data'),
            ),
          ]),
        ),
      );
    });
  }
}

// ─── Batch Details ────────────────────────────────────────────────────────────

class BatchDetailsScreen extends StatefulWidget {
  const BatchDetailsScreen({super.key, this.batchId = 'B-2026-107'});
  final String batchId;

  @override
  State<BatchDetailsScreen> createState() => _BatchDetailsScreenState();
}

class _BatchDetailsScreenState extends State<BatchDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BatchDetailsViewModel>().load(widget.batchId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return Consumer<BatchDetailsViewModel>(builder: (context, vm, _) {
      final b = vm.data;
      return AppScaffold(
        title: isAr ? 'تفاصيل الدفعة' : 'Batch Details',
        subtitle:
            b?.batchId ?? (isAr ? 'تحميل بيانات الدفعة' : 'Loading batch data'),
        child: RefreshIndicator(
          onRefresh: () => vm.load(b?.batchId ?? widget.batchId),
          child: ListView(padding: const EdgeInsets.all(18), children: [
            if (vm.isDemo) _DemoBanner(isAr: isAr),
            if (vm.isLoading && b == null)
              const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: CircularProgressIndicator())),
            if (vm.error != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(vm.error!,
                      style: const TextStyle(color: AppColors.danger)),
                ),
              ),
            if (b != null) ...[
              // ── Batch header ────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14)),
                    child: Icon(_productIcon(b.productType),
                        color: AppColors.primary, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _productLabel(b.productType, isAr),
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${b.batchId} · ${b.status}',
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 12),
                          ),
                        ]),
                  ),
                ]),
              ),
              const SizedBox(height: 16),

              // ── Metrics ─────────────────────────────────────────────
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  StatCard(
                    label: isAr ? 'الكمية المسجلة' : 'Recorded Quantity',
                    value:
                        '${b.totalQuantityKg.toStringAsFixed(0)} ${isAr ? 'كجم' : 'kg'}',
                    icon: Icons.scale_rounded,
                  ),
                  StatCard(
                    label: isAr ? 'الهدر الفعلي' : 'Actual Waste',
                    value:
                        '${b.actualWasteKg.toStringAsFixed(0)} ${isAr ? 'كجم' : 'kg'}',
                    icon: Icons.delete_outline,
                    tint: AppColors.warningBg,
                  ),
                  StatCard(
                    label: isAr ? 'الفحوصات' : 'Inspections',
                    value: '${b.totalInspectedCount}',
                    icon: Icons.fact_check_outlined,
                  ),
                  StatCard(
                    label: isAr ? 'معدل الرفض' : 'Rejection Rate',
                    value: '${b.rejectionRate.toStringAsFixed(1)}%',
                    icon: Icons.cancel_outlined,
                    tint: AppColors.dangerBg,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              SectionTitle(
                isAr ? 'العينات المرتبطة' : 'Related Samples',
                icon: Icons.format_list_bulleted_rounded,
              ),
              const SizedBox(height: 10),
              if (b.samples.isEmpty)
                Text(isAr
                    ? 'لا توجد عينات مرتبطة بالدفعة.'
                    : 'No samples linked to this batch.'),
              ...b.samples.map(
                (sample) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.fact_check_outlined,
                        color: AppColors.primary),
                    title: Text(sample.id,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${sample.predictedClass ?? (isAr ? 'بانتظار النتيجة' : 'Pending Result')} · ${sample.reviewStatus}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: Text(
                      sample.confidence == null
                          ? '—'
                          : '${(sample.confidence! * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => context.go('/inspection/history'),
              icon: const Icon(Icons.history_rounded),
              label:
                  Text(isAr ? 'عرض سجل الفحوصات' : 'View Inspection History'),
            ),
          ]),
        ),
      );
    });
  }
}

// ─── AI Assistant ─────────────────────────────────────────────────────────────

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _input = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send(AiAssistantViewModel vm, {required bool isAr}) {
    final value = _input.text.trim();
    if (value.isEmpty) return;
    _input.clear();
    vm.send(value);
    // Scroll to bottom after send
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    return AppScaffold(
      title: isAr ? 'المساعد الذكي' : 'AI Assistant',
      subtitle: isAr
          ? 'إجابات اعتمادًا على بيانات النظام'
          : 'Answers based on system data',
      child: Consumer<AiAssistantViewModel>(
        builder: (context, vm, _) => Column(children: [
          // ── Error banner ─────────────────────────────────────────────
          if (vm.error != null)
            Container(
              width: double.infinity,
              color: AppColors.warningBg,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Text(vm.error!,
                  style:
                      const TextStyle(color: AppColors.warning, fontSize: 12)),
            ),

          // ── Message list ─────────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: vm.messages.length,
              itemBuilder: (context, index) {
                final message = vm.messages[index];
                return Align(
                  alignment: message.isUser
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    constraints: const BoxConstraints(maxWidth: 320),
                    decoration: BoxDecoration(
                      color: message.isUser
                          ? AppColors.primaryLight
                          : Theme.of(context).colorScheme.surface,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: message.isUser
                            ? const Radius.circular(16)
                            : const Radius.circular(4),
                        bottomRight: message.isUser
                            ? const Radius.circular(4)
                            : const Radius.circular(16),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!message.isUser)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(children: [
                              const Icon(Icons.smart_toy_rounded,
                                  size: 14, color: AppColors.primary),
                              const SizedBox(width: 4),
                              Text(
                                isAr ? 'FreshGuard AI' : 'FreshGuard AI',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ]),
                          ),
                        Text(message.text,
                            style: const TextStyle(height: 1.55, fontSize: 13)),
                        if (message.sources.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              '${isAr ? 'المصادر' : 'Sources'}: ${message.sources.join('، ')}',
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 10),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // ── Processing indicator ──────────────────────────────────────
          if (vm.isProcessing) const LinearProgressIndicator(minHeight: 2),

          // ── Suggested questions ───────────────────────────────────────
          if (vm.messages.length <= 1) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (isAr
                        ? [
                            'ما نسبة الهالك هذا الأسبوع؟',
                            'ما صافي الربح التقديري؟',
                            'ما إجمالي الفحوصات؟',
                            'ما أعلى دفعة إنتاجاً؟',
                          ]
                        : [
                            'What is the waste rate this week?',
                            'What is the estimated net profit?',
                            'What are total inspections?',
                            'Which batch had highest production?',
                          ])
                    .map((q) => ActionChip(
                          label: Text(q, style: const TextStyle(fontSize: 11)),
                          onPressed: () {
                            _input.text = q;
                            _send(vm, isAr: isAr);
                          },
                        ))
                    .toList(),
              ),
            ),
          ],

          // ── Input bar ─────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: const Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(vm, isAr: isAr),
                  decoration: InputDecoration(
                    hintText: isAr ? 'اكتب سؤالك...' : 'Type your question...',
                    prefixIcon: const Icon(Icons.chat_bubble_outline),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: vm.isProcessing ? null : () => _send(vm, isAr: isAr),
                icon: const Icon(Icons.send_rounded),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

String _productLabel(String code, bool isAr) => switch (code.toLowerCase()) {
      'potato' => isAr ? 'بطاطس' : 'Potato',
      'orange' => isAr ? 'برتقال' : 'Orange',
      'tomato' => isAr ? 'طماطم' : 'Tomato',
      'apple' => isAr ? 'تفاح' : 'Apple',
      _ => code,
    };

IconData _productIcon(String code) => switch (code.toLowerCase()) {
      'potato' => Icons.eco_rounded,
      'orange' => Icons.circle_outlined,
      'tomato' => Icons.fiber_manual_record_rounded,
      'apple' => Icons.apple_rounded,
      _ => Icons.inventory_2_outlined,
    };
