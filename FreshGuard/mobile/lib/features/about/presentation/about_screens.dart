import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_preferences.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../data/project_data.dart';

// ═════════════════════════════════════════════════════════════════════════════
//  ABOUT PROJECT SCREEN
// ═════════════════════════════════════════════════════════════════════════════

class AboutProjectScreen extends StatelessWidget {
  const AboutProjectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    return AppScaffold(
      title: isAr ? 'عن المشروع' : 'About Project',
      subtitle: isAr
          ? 'FreshGuard AI — نظام ذكي لمراقبة جودة المنتجات'
          : 'FreshGuard AI — Intelligent Quality Monitoring',
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _HeroSection(isAr: isAr),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ProblemSection(isAr: isAr),
                const SizedBox(height: 28),
                _GoalsSection(isAr: isAr),
                const SizedBox(height: 28),
                _WorkflowSection(isAr: isAr),
                const SizedBox(height: 28),
                _FeaturesSection(isAr: isAr),
                const SizedBox(height: 28),
                _TracksSection(isAr: isAr),
                const SizedBox(height: 28),
                _ImportantPrincipleSection(isAr: isAr),
                const SizedBox(height: 28),
                _VisionSection(isAr: isAr),
                const SizedBox(height: 28),
                _AboutSupervisorsSection(isAr: isAr),
                const SizedBox(height: 28),
                _NavigateToTeamButton(isAr: isAr),
                const SizedBox(height: 8),
                const Text(
                  'Project scope and integration contracts are subject to final team approval.',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Hero ──────────────────────────────────────────────────────────────────────

class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primaryDark, Color(0xFF1E7A58)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.eco_rounded, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    isAr ? 'مشروع تخرج متكامل' : 'Integrated Capstone Project',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Title
            const Text(
              'FreshGuard AI',
              style: TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w900,
                height: 1.1,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isAr
                  ? 'نظام ذكي لمراقبة وفحص جودة الخضروات والفاكهة'
                  : 'Intelligent Quality Monitoring for Fruits & Vegetables',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isAr
                  ? 'نحو فحص أوضح، قرارات أدق، وبيانات تُحدث فارقًا حقيقيًا.'
                  : 'Clearer inspections, sharper decisions, data that makes a real difference.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.80),
                fontSize: 13,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 28),

            // Stats row
            Row(
              children: [
                _HeroStat(
                    value: '6',
                    label: isAr ? 'تيمات' : 'Teams',
                    icon: Icons.groups_rounded),
                const SizedBox(width: 24),
                _HeroStat(
                    value: isAr ? 'AI+' : 'AI+',
                    label: isAr ? 'خدمات ذكية' : 'Smart Services',
                    icon: Icons.smart_toy_rounded),
                const SizedBox(width: 24),
                _HeroStat(
                    value: '3',
                    label: isAr ? 'أدوار' : 'User Roles',
                    icon: Icons.badge_rounded),
              ],
            ),
          ],
        ),
      );
}

class _HeroStat extends StatelessWidget {
  const _HeroStat(
      {required this.value, required this.label, required this.icon});
  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, color: Colors.white70, size: 18),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 18)),
              Text(label,
                  style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ],
          ),
        ],
      );
}

// ── Problem ───────────────────────────────────────────────────────────────────

class _ProblemSection extends StatelessWidget {
  const _ProblemSection({required this.isAr});
  final bool isAr;

  static const _arItems = [
    'فحص كميات كبيرة من المنتجات يدويًا بصورة مستمرة',
    'صعوبة اكتشاف العيوب وعلامات التلف مبكرًا بطريقة موحدة',
    'تشتت نتائج الفحص وعدم ربطها بالمنتج والدفعة والتاريخ',
    'صعوبة متابعة الحالات التي تحتاج قرار مسؤول الجودة',
    'ضعف الرؤية الفورية على نسب الهالك وتكاليفه وتأثيره المالي',
    'غياب نظام يجمع بيانات الخدمات المختلفة في مكان واحد',
  ];

  static const _enItems = [
    'Manually inspecting large product volumes continuously',
    'Difficulty detecting defects and spoilage early in a consistent way',
    'Scattered inspection results not linked to product, batch, or date',
    'Hard to track cases requiring quality manager decision',
    'No live visibility into waste ratios, costs, and financial impact',
    'No single system consolidating data from all services',
  ];

  @override
  Widget build(BuildContext context) => _Section(
        icon: Icons.report_problem_outlined,
        title: isAr ? 'المشكلة التي نعالجها' : 'Problem Statement',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: (isAr ? _arItems : _enItems)
              .map((item) => _BulletRow(text: item))
              .toList(),
        ),
      );
}

// ── Goals ─────────────────────────────────────────────────────────────────────

class _GoalsSection extends StatelessWidget {
  const _GoalsSection({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final goals = isAr
        ? const [
            (
              Icons.document_scanner_outlined,
              'فحص المنتجات بالصور والذكاء الاصطناعي'
            ),
            (
              Icons.analytics_outlined,
              'عرض نتائج الفحص ودرجة الثقة وحالة المنتج'
            ),
            (
              Icons.verified_user_outlined,
              'مراجعة الحالات المشتبه بها وتسجيل القرار البشري'
            ),
            (
              Icons.inventory_2_outlined,
              'حفظ بيانات المنتجات والدفعات وعمليات الفحص'
            ),
            (
              Icons.notifications_outlined,
              'إرسال تنبيهات فورية للأشخاص المعنيين'
            ),
            (
              Icons.dashboard_outlined,
              'لوحة معلومات للمؤشرات والجودة والإنتاج والهالك'
            ),
            (Icons.chat_outlined, 'مساعد ذكي للاستعلام عن البيانات والتقارير'),
            (
              Icons.hub_outlined,
              'ربط مكونات النظام بصورة موثوقة وقابلة للتوسع'
            ),
          ]
        : const [
            (
              Icons.document_scanner_outlined,
              'Inspect products using images and AI'
            ),
            (
              Icons.analytics_outlined,
              'Display inspection results, confidence, and status'
            ),
            (
              Icons.verified_user_outlined,
              'Review flagged cases and record human decisions'
            ),
            (
              Icons.inventory_2_outlined,
              'Store products, batches, and inspection records'
            ),
            (
              Icons.notifications_outlined,
              'Send real-time alerts to relevant personnel'
            ),
            (
              Icons.dashboard_outlined,
              'Dashboard for quality, production, and waste indicators'
            ),
            (
              Icons.chat_outlined,
              'AI assistant for data queries and report summaries'
            ),
            (
              Icons.hub_outlined,
              'Connect system components reliably and at scale'
            ),
          ];

    return _Section(
      icon: Icons.flag_outlined,
      title: isAr ? 'أهداف المشروع' : 'Project Goals',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: goals.map((g) => _GoalChip(icon: g.$1, label: g.$2)).toList(),
      ),
    );
  }
}

class _GoalChip extends StatelessWidget {
  const _GoalChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
}

// ── Workflow ──────────────────────────────────────────────────────────────────

class _WorkflowSection extends StatelessWidget {
  const _WorkflowSection({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final steps = isAr
        ? const [
            (
              Icons.photo_camera_outlined,
              'صورة المنتج',
              'التقاط أو رفع صورة واضحة للعينة'
            ),
            (
              Icons.psychology_alt_outlined,
              'تحليل AI',
              'تصنيف المنتج واكتشاف العيوب'
            ),
            (
              Icons.fact_check_outlined,
              'نتيجة الفحص',
              'عرض التصنيف ودرجة الثقة والحالة'
            ),
            (
              Icons.rate_review_outlined,
              'مراجعة بشرية',
              'قرار مسؤول الجودة عند الحاجة'
            ),
            (
              Icons.bar_chart_rounded,
              'تقارير وتحليلات',
              'مؤشرات الإنتاج والهالك والمالية'
            ),
          ]
        : const [
            (
              Icons.photo_camera_outlined,
              'Product Image',
              'Capture or upload a clear sample photo'
            ),
            (
              Icons.psychology_alt_outlined,
              'AI Analysis',
              'Classify product and detect defects'
            ),
            (
              Icons.fact_check_outlined,
              'Inspection Result',
              'Show classification, confidence & status'
            ),
            (
              Icons.rate_review_outlined,
              'Human Review',
              'Quality manager decision when needed'
            ),
            (
              Icons.bar_chart_rounded,
              'Reports & Analytics',
              'Production, waste and financial KPIs'
            ),
          ];

    return _Section(
      icon: Icons.account_tree_outlined,
      title: isAr ? 'كيف يعمل النظام؟' : 'How It Works',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(steps.length * 2 - 1, (i) {
            if (i.isOdd) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  isAr
                      ? Icons.arrow_back_ios_rounded
                      : Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.muted,
                ),
              );
            }
            final step = steps[i ~/ 2];
            return _WorkflowStep(
              icon: step.$1,
              title: step.$2,
              description: step.$3,
              number: i ~/ 2 + 1,
            );
          }),
        ),
      ),
    );
  }
}

class _WorkflowStep extends StatelessWidget {
  const _WorkflowStep({
    required this.icon,
    required this.title,
    required this.description,
    required this.number,
  });
  final IconData icon;
  final String title;
  final String description;
  final int number;

  @override
  Widget build(BuildContext context) => Container(
        width: 120,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 24),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$number',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
}

// ── Features ──────────────────────────────────────────────────────────────────

class _FeaturesSection extends StatelessWidget {
  const _FeaturesSection({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final features = isAr
        ? const [
            (
              Icons.photo_camera_outlined,
              'فحص بالصور',
              'التقاط أو رفع صور المنتجات للتحليل'
            ),
            (
              Icons.psychology_alt_outlined,
              'تحليل AI',
              'نتائج الذكاء الاصطناعي ودرجة الثقة'
            ),
            (
              Icons.verified_user_outlined,
              'مراجعة الجودة',
              'قرارات المراجع البشري وسجلها'
            ),
            (
              Icons.notifications_active_outlined,
              'تنبيهات',
              'إشعارات فورية للحالات المهمة'
            ),
            (
              Icons.history_rounded,
              'السجل',
              'تاريخ الفحوصات والدفعات والقرارات'
            ),
            (
              Icons.dashboard_outlined,
              'لوحة المعلومات',
              'مؤشرات الأداء والإنتاج والمالية'
            ),
            (
              Icons.bar_chart_rounded,
              'التقارير',
              'تصدير التقارير وعرض الاتجاهات'
            ),
            (
              Icons.chat_outlined,
              'المساعد الذكي',
              'استعلام عن البيانات بلغة طبيعية'
            ),
          ]
        : const [
            (
              Icons.photo_camera_outlined,
              'Image Inspection',
              'Capture or upload product photos for analysis'
            ),
            (
              Icons.psychology_alt_outlined,
              'AI Analysis',
              'AI results with confidence scoring'
            ),
            (
              Icons.verified_user_outlined,
              'Quality Review',
              'Human reviewer decisions and history'
            ),
            (
              Icons.notifications_active_outlined,
              'Alerts',
              'Instant notifications for critical cases'
            ),
            (
              Icons.history_rounded,
              'History Log',
              'Inspection, batch, and decision history'
            ),
            (
              Icons.dashboard_outlined,
              'Dashboard',
              'Performance, production and financial KPIs'
            ),
            (
              Icons.bar_chart_rounded,
              'Reports',
              'Export reports and trend visualization'
            ),
            (
              Icons.chat_outlined,
              'AI Assistant',
              'Natural language data queries and summaries'
            ),
          ];

    return _Section(
      icon: Icons.auto_awesome_outlined,
      title: isAr ? 'الوظائف الرئيسية' : 'Main Features',
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.5,
        children: features
            .map((f) => _FeatureCard(icon: f.$1, title: f.$2, body: f.$3))
            .toList(),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard(
      {required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(height: 7),
            Text(title,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 3),
            Flexible(
              child: Text(body,
                  style: const TextStyle(
                      color: AppColors.muted, fontSize: 10, height: 1.4),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      );
}

// ── Tracks ────────────────────────────────────────────────────────────────────

class _TracksSection extends StatelessWidget {
  const _TracksSection({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) => _Section(
        icon: Icons.layers_outlined,
        title: isAr ? 'التخصصات المشاركة' : 'Project Tracks',
        child: Column(
          children:
              kProjectTeams.map((t) => _TrackRow(team: t, isAr: isAr)).toList(),
        ),
      );
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({required this.team, required this.isAr});
  final ProjectTeam team;
  final bool isAr;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: team.accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(team.icon, color: team.accentColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? team.nameAr : team.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isAr ? team.shortDescriptionAr : team.shortDescription,
                    style: const TextStyle(
                        color: AppColors.muted, fontSize: 11, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

// ── Principle ─────────────────────────────────────────────────────────────────

class _ImportantPrincipleSection extends StatelessWidget {
  const _ImportantPrincipleSection({required this.isAr});
  final bool isAr;

  static const _arItems = [
    'درجة ثقة النموذج تعبّر عن ثقته في تصنيفه، لا عن أمان المنتج.',
    'نتيجة الاشتباه لا تساوي قرار رفض بشري نهائي.',
    'قرار الرفض البشري لا ينشئ تلقائيًا سجل هالك.',
    'الهالك يُسجّل اعتمادًا على سجلات التشغيل والمخازن، وليس استنتاجًا من AI.',
    'التحقق من الصلاحيات مسؤولية Backend؛ إخفاء الشاشات مجرد طبقة UX.',
  ];

  static const _enItems = [
    'Model confidence reflects classification certainty, not food safety.',
    'An AI suspicion flag is not a final human rejection.',
    'A human rejection does not automatically create a waste record.',
    'Waste is recorded from operational / warehouse logs, not inferred from AI.',
    'Permission enforcement is Backend responsibility; hiding screens is UX only.',
  ];

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.warningBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.info_outline,
                  color: AppColors.warning, size: 20),
              const SizedBox(width: 8),
              Text(
                isAr ? 'مبادئ جوهرية في منطق النظام' : 'Core System Principles',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.warning,
                  fontSize: 14,
                ),
              ),
            ]),
            const SizedBox(height: 10),
            ...(isAr ? _arItems : _enItems).map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ',
                        style: TextStyle(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w900)),
                    Expanded(
                      child: Text(item,
                          style: const TextStyle(
                              color: AppColors.warning,
                              fontSize: 12,
                              height: 1.5)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

// ── Vision ────────────────────────────────────────────────────────────────────

class _VisionSection extends StatelessWidget {
  const _VisionSection({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primaryDark, AppColors.primary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.visibility_outlined,
                  color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text(
                isAr ? 'رؤية المشروع' : 'Project Vision',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Text(
              isAr
                  ? 'نظام رقمي مترابط يساعد فرق الجودة على اكتشاف '
                      'المشكلات بسرعة، ويمنح الإدارة رؤية واضحة على '
                      'الإنتاج والهالك والأداء المالي، لاتخاذ قرارات '
                      'أفضل مبنية على بيانات حقيقية.'
                  : 'A connected digital system that helps quality teams '
                      'detect issues faster, and gives management clear '
                      'visibility into production, waste, and financial '
                      'performance — enabling decisions grounded in real data.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.90),
                fontSize: 13,
                height: 1.7,
              ),
            ),
          ],
        ),
      );
}

// ── Navigate to teams ─────────────────────────────────────────────────────────

class _AboutSupervisorsSection extends StatelessWidget {
  const _AboutSupervisorsSection({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: const Color(0xFF8B6914).withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(children: [
              const Icon(Icons.workspace_premium_rounded,
                  color: Color(0xFF8B6914), size: 22),
              const SizedBox(width: 8),
              Text(
                isAr ? 'تحت إشراف' : 'Under Supervision of',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: Color(0xFF5C4109),
                ),
              ),
            ]),
            const SizedBox(height: 14),

            // Supervisors list
            ...kProjectSupervisors.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: s.accentColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(s.icon, color: s.accentColor, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? s.nameAr : s.nameEn,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                        Text(
                          isAr ? s.titleAr : s.titleEn,
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      );
}

// ── Navigate to teams ─────────────────────────────────────────────────────────

class _NavigateToTeamButton extends StatelessWidget {
  const _NavigateToTeamButton({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
        onPressed: () => context.push('/team'),
        icon: const Icon(Icons.groups_rounded),
        label: Text(isAr ? 'تعرف على الفريق' : 'Meet the Team'),
      );
}

// ═════════════════════════════════════════════════════════════════════════════
//  PROJECT TEAM SCREEN
// ═════════════════════════════════════════════════════════════════════════════

class ProjectTeamScreen extends StatefulWidget {
  const ProjectTeamScreen({super.key});

  @override
  State<ProjectTeamScreen> createState() => _ProjectTeamScreenState();
}

class _ProjectTeamScreenState extends State<ProjectTeamScreen> {
  String? _expandedId;

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return AppScaffold(
      title: isAr ? 'فريق المشروع' : 'Project Team',
      subtitle: isAr
          ? 'التخصصات والفرق المشاركة في FreshGuard AI'
          : 'All tracks participating in FreshGuard AI',
      child: ListView(
        children: [
          // ── Header banner ────────────────────────────────────────────────
          _TeamPageBanner(isAr: isAr),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Supervisors ───────────────────────────────────────────
                _SupervisorsSection(isAr: isAr),
                const SizedBox(height: 28),

                // ── Section title ─────────────────────────────────────────
                Text(
                  isAr ? 'الفرق الستة' : 'The Six Tracks',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  isAr
                      ? 'كل فريق مسؤول عن جزء متخصص من النظام ويتكامل مع البقية.'
                      : 'Each track owns a specialized part of the system and integrates with the rest.',
                  style: const TextStyle(
                      color: AppColors.muted, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 20),

                // ── Team cards ────────────────────────────────────────────
                ...kProjectTeams.map((team) => _TeamCard(
                      team: team,
                      isAr: isAr,
                      isExpanded: _expandedId == team.id,
                      onToggle: () => setState(() {
                        _expandedId = _expandedId == team.id ? null : team.id;
                      }),
                    )),

                const SizedBox(height: 20),

                // ── Pending members notice ────────────────────────────────
                _PendingMembersNotice(isAr: isAr),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Team page banner ──────────────────────────────────────────────────────────

class _SupervisorsSection extends StatelessWidget {
  const _SupervisorsSection({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Section header ────────────────────────────────────────────
          Row(children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.workspace_premium_rounded,
                  color: Color(0xFF8B6914), size: 18),
            ),
            const SizedBox(width: 10),
            Text(
              isAr ? 'تحت إشراف' : 'Under Supervision of',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.text,
              ),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            isAr
                ? 'الأساتذة المشرفون على المشروع من إدارة الكلية والفريق التقني'
                : 'Faculty administration and technical supervisors overseeing the project',
            style: const TextStyle(
                color: AppColors.muted, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 14),

          // ── Dean & Vice Dean (prominent row) ─────────────────────────
          Row(children: [
            Expanded(
              child: _SupervisorCard(
                supervisor: kProjectSupervisors[0],
                isAr: isAr,
                prominent: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SupervisorCard(
                supervisor: kProjectSupervisors[1],
                isAr: isAr,
                prominent: true,
              ),
            ),
          ]),
          const SizedBox(height: 10),

          // ── Academic & Technical supervisors ─────────────────────────
          ...kProjectSupervisors.skip(2).map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _SupervisorCard(
                      supervisor: s, isAr: isAr, prominent: false),
                ),
              ),
        ],
      );
}

class _SupervisorCard extends StatelessWidget {
  const _SupervisorCard({
    required this.supervisor,
    required this.isAr,
    required this.prominent,
  });

  final ProjectSupervisor supervisor;
  final bool isAr;
  final bool prominent;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(prominent ? 14 : 12),
        decoration: BoxDecoration(
          gradient: prominent
              ? LinearGradient(
                  colors: [
                    supervisor.accentColor.withValues(alpha: 0.08),
                    supervisor.accentColor.withValues(alpha: 0.03),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: prominent ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: supervisor.accentColor.withValues(
              alpha: prominent ? 0.35 : 0.20,
            ),
            width: prominent ? 1.5 : 1.0,
          ),
          boxShadow: prominent
              ? [
                  BoxShadow(
                    color: supervisor.accentColor.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: prominent
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: supervisor.accentColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(supervisor.icon,
                        color: supervisor.accentColor, size: 20),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isAr ? supervisor.nameAr : supervisor.nameEn,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                      color: supervisor.accentColor,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: supervisor.accentColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isAr ? supervisor.titleAr : supervisor.titleEn,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: supervisor.accentColor,
                      ),
                    ),
                  ),
                ],
              )
            : Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: supervisor.accentColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(supervisor.icon,
                      color: supervisor.accentColor, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? supervisor.nameAr : supervisor.nameEn,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isAr ? supervisor.titleAr : supervisor.titleEn,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ]),
      );
}

// ── Team page banner ──────────────────────────────────────────────────────────

class _TeamPageBanner extends StatelessWidget {
  const _TeamPageBanner({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF103E30), Color(0xFF1B5E42)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr ? 'فريق FreshGuard AI' : 'FreshGuard AI Team',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isAr
                  ? 'مشروع أكاديمي متكامل يجمع ستة تخصصات للبناء على '
                      'أسس Computational Intelligence والأنظمة الموزعة.'
                  : 'An integrated academic project uniting six specializations '
                      'built on Computational Intelligence and Distributed Systems.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.80),
                fontSize: 13,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _TeamBannerBadge(
                    label: isAr ? '6 فرق' : '6 Tracks',
                    icon: Icons.groups_rounded),
                const SizedBox(width: 12),
                _TeamBannerBadge(
                    label: isAr ? 'نظام متكامل' : 'Integrated System',
                    icon: Icons.hub_outlined),
                const SizedBox(width: 12),
                _TeamBannerBadge(
                    label: isAr ? 'AI + Distributed' : 'AI + Distributed',
                    icon: Icons.smart_toy_rounded),
              ],
            ),
          ],
        ),
      );
}

class _TeamBannerBadge extends StatelessWidget {
  const _TeamBannerBadge({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 14),
            const SizedBox(width: 5),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

// ── Team card ─────────────────────────────────────────────────────────────────

class _TeamCard extends StatelessWidget {
  const _TeamCard({
    required this.team,
    required this.isAr,
    required this.isExpanded,
    required this.onToggle,
  });

  final ProjectTeam team;
  final bool isAr;
  final bool isExpanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isExpanded
                  ? team.accentColor.withValues(alpha: 0.5)
                  : AppColors.border,
              width: isExpanded ? 1.5 : 1,
            ),
            boxShadow: isExpanded
                ? [
                    BoxShadow(
                      color: team.accentColor.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    )
                  ]
                : [],
          ),
          child: Column(
            children: [
              // ── Header (always visible) ─────────────────────────────────
              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    // Icon
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: team.accentColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(team.icon, color: team.accentColor, size: 26),
                    ),
                    const SizedBox(width: 14),
                    // Name + description
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? team.nameAr : team.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isAr
                                ? team.shortDescriptionAr
                                : team.shortDescription,
                            style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 11,
                                height: 1.4),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Expand arrow
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: team.accentColor,
                      ),
                    ),
                  ]),
                ),
              ),

              // ── Expanded details ────────────────────────────────────────
              if (isExpanded) ...[
                Divider(
                    height: 1, color: team.accentColor.withValues(alpha: 0.2)),
                _TeamDetails(team: team, isAr: isAr),
              ],
            ],
          ),
        ),
      );
}

class _TeamDetails extends StatelessWidget {
  const _TeamDetails({required this.team, required this.isAr});
  final ProjectTeam team;
  final bool isAr;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Responsibilities ─────────────────────────────────────────
            Text(
              isAr ? 'المسؤوليات الرئيسية' : 'Key Responsibilities',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: team.accentColor,
              ),
            ),
            const SizedBox(height: 8),
            ...(isAr ? team.responsibilitiesAr : team.responsibilities).map(
              (r) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 5),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: team.accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(r,
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.text,
                              height: 1.5)),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Members ───────────────────────────────────────────────────
            Text(
              isAr ? 'أعضاء الفريق' : 'Team Members',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: team.accentColor,
              ),
            ),
            const SizedBox(height: 8),
            if (team.members.isEmpty)
              _EmptyMembersState(isAr: isAr, accentColor: team.accentColor)
            else ...[
              // Team lead first — highlighted card
              ...team.members.where((m) => m.isLead).map((m) => _MemberCard(
                    member: m,
                    isAr: isAr,
                    isLead: true,
                    accentColor: team.accentColor,
                  )),
              // Other members
              ...team.members.where((m) => !m.isLead).map((m) => _MemberCard(
                    member: m,
                    isAr: isAr,
                    accentColor: team.accentColor,
                  )),
            ],
          ],
        ),
      );
}

// ── Member card ───────────────────────────────────────────────────────────────

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.isAr,
    required this.accentColor,
    this.isLead = false,
  });

  final TeamMember member;
  final bool isAr;
  final bool isLead;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    if (isLead) {
      // ── Lead card — full width, prominent ─────────────────────────
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              accentColor.withValues(alpha: 0.14),
              accentColor.withValues(alpha: 0.06),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.40),
            width: 1.5,
          ),
        ),
        child: Row(children: [
          // Avatar
          CircleAvatar(
            radius: 24,
            backgroundColor: accentColor.withValues(alpha: 0.15),
            child: Text(
              member.fullName.isNotEmpty
                  ? member.fullName.characters.first
                  : '?',
              style: TextStyle(
                color: accentColor,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.fullName,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 3),
                Row(children: [
                  Icon(Icons.star_rounded, size: 13, color: accentColor),
                  const SizedBox(width: 4),
                  Text(
                    isAr ? member.role : member.roleEn,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ]),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isAr ? 'قائد' : 'Lead',
              style: TextStyle(
                color: accentColor,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ]),
      );
    }

    // ── Regular member card ──────────────────────────────────────────
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.50),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        // Avatar initials
        CircleAvatar(
          radius: 18,
          backgroundColor: accentColor.withValues(alpha: 0.12),
          child: Text(
            member.fullName.isNotEmpty ? member.fullName.characters.first : '?',
            style: TextStyle(
              color: accentColor,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                member.fullName,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              Text(
                isAr ? member.role : member.roleEn,
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}

// ── Empty members state ───────────────────────────────────────────────────────

class _EmptyMembersState extends StatelessWidget {
  const _EmptyMembersState({required this.isAr, required this.accentColor});
  final bool isAr;
  final Color accentColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: accentColor.withValues(alpha: 0.2),
              style: BorderStyle.solid),
        ),
        child: Row(children: [
          Icon(Icons.group_add_outlined, color: accentColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isAr
                  ? 'سيتم إضافة أسماء الأعضاء بعد استلام القائمة الرسمية واعتمادها.'
                  : 'Team members will be added after official names and roles are confirmed.',
              style: TextStyle(
                  color: accentColor,
                  fontSize: 11,
                  height: 1.5,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ]),
      );
}

// ── Pending members notice ────────────────────────────────────────────────────

class _PendingMembersNotice extends StatelessWidget {
  const _PendingMembersNotice({required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.blueBg,
          borderRadius: BorderRadius.circular(14),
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
                    isAr
                        ? 'بيانات الأعضاء بانتظار الاعتماد'
                        : 'Member data pending confirmation',
                    style: const TextStyle(
                        color: AppColors.blue,
                        fontWeight: FontWeight.w800,
                        fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAr
                        ? 'لن تُعرض أسماء أو مناصب إلا بعد استلام القوائم '
                            'الرسمية والموافقة على عرضها. الصفحة جاهزة '
                            'لاستقبال البيانات عند توفرها.'
                        : 'No names or roles will appear until official lists are '
                            'received and consent to publish is confirmed. '
                            'The page is ready to receive data when available.',
                    style: const TextStyle(
                        color: AppColors.blue, fontSize: 11, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

// ═════════════════════════════════════════════════════════════════════════════
//  SHARED HELPERS
// ═════════════════════════════════════════════════════════════════════════════

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Text(title,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.text)),
          ]),
          const SizedBox(height: 14),
          child,
        ],
      );
}

class _BulletRow extends StatelessWidget {
  const _BulletRow({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: CircleAvatar(
              radius: 3,
              backgroundColor: AppColors.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: AppColors.muted, height: 1.5, fontSize: 13)),
          ),
        ]),
      );
}
