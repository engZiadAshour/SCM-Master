import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_preferences.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/section_title.dart';
import '../../../core/widgets/stat_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.role = 'Inspector'});

  final String role;

  String _title(bool isAr) => switch (role) {
        'Quality Manager' =>
          isAr ? 'لوحة مدير الجودة' : 'Quality Manager Dashboard',
        'Company Manager' =>
          isAr ? 'لوحة مدير الشركة' : 'Company Manager Dashboard',
        _ => isAr ? 'لوحة مفتش الجودة' : 'Inspector Dashboard',
      };

  Color get _roleColor => switch (role) {
        'Quality Manager' => AppColors.blue,
        'Company Manager' => AppColors.warning,
        _ => AppColors.primary,
      };

  IconData get _roleIcon => switch (role) {
        'Quality Manager' => Icons.verified_user_outlined,
        'Company Manager' => Icons.business_center_outlined,
        _ => Icons.document_scanner_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final isInspector = role == 'Inspector';
    final isQuality = role == 'Quality Manager';
    final isCompany = role == 'Company Manager';
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return AppScaffold(
      title: _title(isAr),
      subtitle: isAr ? 'ملخص الأداء اليومي' : 'Daily Performance Summary',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          // ── Role badge ─────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: _roleColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _roleColor.withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              Icon(_roleIcon, color: _roleColor, size: 16),
              const SizedBox(width: 8),
              Text(
                isInspector
                    ? (isAr ? 'مفتش الجودة' : 'Quality Inspector')
                    : isQuality
                        ? (isAr ? 'مدير الجودة' : 'Quality Manager')
                        : (isAr ? 'مدير الشركة' : 'Company Manager'),
                style: TextStyle(
                    color: _roleColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12),
              ),
              const Spacer(),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                isAr ? 'متصل' : 'Online',
                style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600),
              ),
            ]),
          ),

          // ── Hero banner ────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isInspector
                    ? const [AppColors.primaryDark, AppColors.primary]
                    : isQuality
                        ? [
                            const Color(0xFF1A3A6B),
                            AppColors.blue,
                          ]
                        : [
                            const Color(0xFF6B3A00),
                            AppColors.warning,
                          ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'مرحبًا بك 👋' : 'Welcome 👋',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.80),
                          fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isInspector
                          ? (isAr
                              ? 'خلّي الجودة أوضح\nوالقرار أسرع'
                              : 'Clearer quality,\nfaster decisions')
                          : isQuality
                              ? (isAr
                                  ? 'راجع الحالات\nواتخذ القرار'
                                  : 'Review cases,\nmake decisions')
                              : (isAr
                                  ? 'تابع مؤشراتك\nواتخذ قراراتك'
                                  : 'Track your KPIs,\nmake informed decisions'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        height: 1.35,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => context.push(
                        isInspector
                            ? '/inspection/new'
                            : isQuality
                                ? '/quality/reviews'
                                : '/management/analytics',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.22),
                        foregroundColor: Colors.white,
                      ),
                      icon: Icon(isInspector
                          ? Icons.add_a_photo_outlined
                          : isQuality
                              ? Icons.rate_review_outlined
                              : Icons.bar_chart_rounded),
                      label: Text(
                        isInspector
                            ? (isAr ? 'ابدأ فحص جديد' : 'New Inspection')
                            : isQuality
                                ? (isAr ? 'راجع الحالات' : 'Review Cases')
                                : (isAr ? 'عرض التحليلات' : 'View Analytics'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                isInspector
                    ? Icons.eco_rounded
                    : isQuality
                        ? Icons.verified_user_rounded
                        : Icons.business_center_rounded,
                size: 68,
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ]),
          ),

          const SizedBox(height: 24),
          SectionTitle(
            isAr ? 'نظرة عامة' : 'Overview',
            icon: Icons.dashboard_outlined,
          ),
          const SizedBox(height: 12),

          // ── KPI grid ───────────────────────────────────────────────
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.22,
            children: isInspector
                ? [
                    StatCard(
                      label: isAr ? 'فحوصاتي اليوم' : 'My Inspections Today',
                      value: '24',
                      icon: Icons.document_scanner_outlined,
                    ),
                    StatCard(
                      label: isAr ? 'بانتظار المراجعة' : 'Pending Review',
                      value: '03',
                      icon: Icons.hourglass_top_rounded,
                      tint: AppColors.warningBg,
                    ),
                    StatCard(
                      label: isAr ? 'مكتملة' : 'Completed',
                      value: '19',
                      icon: Icons.check_circle_outline_rounded,
                    ),
                    StatCard(
                      label: isAr ? 'تحتاج متابعة' : 'Need Follow-up',
                      value: '02',
                      icon: Icons.flag_outlined,
                      tint: AppColors.blueBg,
                    ),
                  ]
                : isQuality
                    ? [
                        StatCard(
                          label: isAr ? 'إجمالي الفحوصات' : 'Total Inspections',
                          value: '1,248',
                          icon: Icons.fact_check_outlined,
                        ),
                        StatCard(
                          label: isAr ? 'مراجعات معلقة' : 'Pending Reviews',
                          value: '5',
                          icon: Icons.pending_actions_rounded,
                          tint: AppColors.warningBg,
                        ),
                        StatCard(
                          label: isAr ? 'مرفوض بشريًا' : 'Human Rejected',
                          value: '42',
                          icon: Icons.cancel_outlined,
                          tint: AppColors.dangerBg,
                        ),
                        StatCard(
                          label: isAr ? 'تمت المراجعة' : 'Reviewed',
                          value: '93%',
                          icon: Icons.verified_outlined,
                        ),
                      ]
                    : [
                        StatCard(
                          label: isAr ? 'إنتاج مسجل' : 'Recorded Production',
                          value: isAr ? '84 طن' : '84 tons',
                          icon: Icons.inventory_2_outlined,
                        ),
                        StatCard(
                          label: isAr ? 'نسبة الجودة' : 'Quality Rate',
                          value: '94.2%',
                          icon: Icons.trending_up_rounded,
                        ),
                        StatCard(
                          label: isAr ? 'الهالك المسجل' : 'Recorded Waste',
                          value: isAr ? '320 كجم' : '320 kg',
                          icon: Icons.delete_outline_rounded,
                          tint: AppColors.warningBg,
                        ),
                        StatCard(
                          label: isAr ? 'صافي الربح' : 'Net Profit',
                          value: isAr ? '60k ج.م' : '60k EGP',
                          icon: Icons.account_balance_wallet_outlined,
                        ),
                      ],
          ),

          const SizedBox(height: 24),
          SectionTitle(
            isAr ? 'الوصول السريع' : 'Quick Access',
            icon: Icons.flash_on_rounded,
          ),
          const SizedBox(height: 12),

          // ── Inspector links ────────────────────────────────────────
          if (!isCompany)
            _QuickTile(
              icon: Icons.add_a_photo_outlined,
              title: isAr ? 'فحص جديد' : 'New Inspection',
              subtitle: isAr
                  ? 'التقاط أو رفع صورة للمنتج'
                  : 'Capture or upload a product image',
              route: '/inspection/new',
              color: AppColors.primary,
            ),
          _QuickTile(
            icon: Icons.history_rounded,
            title: isAr ? 'سجل الفحوصات' : 'Inspection History',
            subtitle: isAr
                ? 'عرض التفاصيل والحالات السابقة'
                : 'View details and past cases',
            route: '/inspection/history',
            color: AppColors.primary,
          ),

          // ── Quality Manager links ──────────────────────────────────
          if (isQuality) ...[
            _QuickTile(
              icon: Icons.rate_review_outlined,
              title: isAr ? 'مراجعات معلقة' : 'Pending Reviews',
              subtitle: isAr
                  ? 'الحالات التي تحتاج قرارًا بشريًا'
                  : 'Cases requiring a human decision',
              route: '/quality/reviews',
              color: AppColors.blue,
            ),
            _QuickTile(
              icon: Icons.notifications_active_outlined,
              title: isAr ? 'تنبيهات الجودة' : 'Quality Alerts',
              subtitle: isAr
                  ? 'الحالات العاجلة التي تحتاج تدخلًا'
                  : 'Urgent cases requiring attention',
              route: '/quality/alerts',
              color: AppColors.danger,
            ),
            _QuickTile(
              icon: Icons.history_edu_rounded,
              title: isAr ? 'سجل القرارات' : 'Decision History',
              subtitle: isAr
                  ? 'القرارات البشرية السابقة'
                  : 'Past human review decisions',
              route: '/quality/review-history',
              color: AppColors.blue,
            ),
          ],

          // ── Company Manager links ──────────────────────────────────
          if (isCompany) ...[
            _QuickTile(
              icon: Icons.bar_chart_rounded,
              title: isAr ? 'تحليلات الجودة' : 'Quality Analytics',
              subtitle: isAr
                  ? 'مؤشرات الفحص والجودة والرفض'
                  : 'Inspection, quality and rejection KPIs',
              route: '/management/analytics',
              color: AppColors.warning,
            ),
            _QuickTile(
              icon: Icons.inventory_2_outlined,
              title: isAr ? 'تقرير الإنتاج' : 'Production Report',
              subtitle: isAr
                  ? 'الدفعات ومؤشرات الإنتاج'
                  : 'Batches and production indicators',
              route: '/management/production',
              color: AppColors.primary,
            ),
            _QuickTile(
              icon: Icons.account_balance_wallet_outlined,
              title: isAr ? 'الملخص المالي' : 'Financial Summary',
              subtitle: isAr
                  ? 'الإيرادات والتكاليف وصافي الربح'
                  : 'Revenue, costs and net profit',
              route: '/management/financial',
              color: AppColors.warning,
            ),
            _QuickTile(
              icon: Icons.smart_toy_outlined,
              title: isAr ? 'المساعد الذكي' : 'AI Assistant',
              subtitle: isAr
                  ? 'اسأل عن بيانات الشركة والمؤشرات'
                  : 'Ask about company data and KPIs',
              route: '/assistant',
              color: AppColors.blue,
            ),
          ],

          const SizedBox(height: 16),

          // ── Demo notice ────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.blueBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.blue.withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: AppColors.blue, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? 'وضع تجريبي نشط' : 'Demo Mode Active',
                        style: const TextStyle(
                            color: AppColors.blue,
                            fontWeight: FontWeight.w700,
                            fontSize: 12),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isAr
                            ? 'الأرقام المعروضة بيانات توضيحية فقط. ستُستبدل ببيانات الـ API الفعلية عند ربط الخادم.'
                            : 'Figures shown are illustrative only. They will be replaced with real API data once the server is connected.',
                        style: const TextStyle(
                            color: AppColors.blue, height: 1.5, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Quick Tile ───────────────────────────────────────────────────────────────

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
    required this.color,
  });

  final IconData icon;
  final String title, subtitle, route;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push(route),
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
                            fontSize: 11, color: AppColors.muted)),
                  ],
                ),
              ),
              Icon(
                context.read<AppPreferences>().locale.languageCode == 'ar'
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
