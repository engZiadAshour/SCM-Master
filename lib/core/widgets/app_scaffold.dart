import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/auth/presentation/login_view_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_preferences.dart';

/// Shared authenticated shell. Directionality is inherited from [MaterialApp]
/// so Arabic/English layouts stay consistent across every feature screen.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.showMenu = true,
    this.actions,
    // floatingActionButton intentionally removed — it caused
    // "RenderStack NEEDS-LAYOUT" hit-test crashes in RTL mode on web.
    // Screens that need an FAB should wrap their own Scaffold directly.
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final bool showMenu;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // Use GoRouter.canPop() — safer than ModalRoute.canPop for GoRouter stacks.
    // Double-checked in onPressed to prevent "popped last page" assertion.
    final canPop = GoRouter.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        // Leading: back arrow when there is a GoRouter route to pop,
        // otherwise Flutter's automaticallyImplyLeading will show the
        // hamburger icon for the drawer.
        leading: canPop
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: 'رجوع',
                onPressed: () {
                  if (GoRouter.of(context).canPop()) {
                    context.pop();
                  }
                },
              )
            : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 11,
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
        actions: [
          ...?actions,
          const _QuickSettings(),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => context.push('/profile'),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.person_rounded,
                    color: colors.onPrimaryContainer,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      // Drawer only shown when there is nothing to pop (root screens).
      drawer: (!canPop && showMenu) ? const _AppDrawer() : null,
      body: SafeArea(child: child),
    );
  }
}

// ─── Quick Settings ───────────────────────────────────────────────────────────

class _QuickSettings extends StatelessWidget {
  const _QuickSettings();

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<AppPreferences>();
    final isAr = prefs.locale.languageCode == 'ar';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Globe: toggle AR ↔ EN
        IconButton(
          icon: const Icon(Icons.language_rounded),
          tooltip: isAr ? 'Switch to English' : 'التبديل إلى العربية',
          onPressed: () => prefs.setLocale(
            isAr ? const Locale('en') : const Locale('ar'),
          ),
        ),
        // Brightness: Light → Dark → System → Light …
        IconButton(
          icon: Icon(_brightnessIcon(prefs.themeMode)),
          tooltip: _brightnessLabel(prefs.themeMode, isAr),
          onPressed: () => prefs.setThemeMode(_nextTheme(prefs.themeMode)),
        ),
      ],
    );
  }

  IconData _brightnessIcon(ThemeMode mode) => switch (mode) {
        ThemeMode.light => Icons.light_mode_rounded,
        ThemeMode.dark => Icons.dark_mode_rounded,
        ThemeMode.system => Icons.brightness_auto_rounded,
      };

  String _brightnessLabel(ThemeMode mode, bool isAr) => switch (mode) {
        ThemeMode.light =>
          isAr ? 'فاتح — تبديل إلى داكن' : 'Light — switch to Dark',
        ThemeMode.dark =>
          isAr ? 'داكن — تبديل إلى تلقائي' : 'Dark — switch to System',
        ThemeMode.system =>
          isAr ? 'تلقائي — تبديل إلى فاتح' : 'System — switch to Light',
      };

  ThemeMode _nextTheme(ThemeMode current) => switch (current) {
        ThemeMode.light => ThemeMode.dark,
        ThemeMode.dark => ThemeMode.system,
        ThemeMode.system => ThemeMode.light,
      };
}

// ─────────────────────────────────────────────────────────────────────────────

class _AppDrawer extends StatelessWidget {
  const _AppDrawer();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final session = vm.session;
    final role = session?.role ?? vm.selectedRole;
    final name = session?.fullName ?? 'مستخدم FreshGuard';
    final facility = session?.facility;
    final isInspector = role == 'Inspector';
    final isQuality = role == 'Quality Manager';
    final isCompany = role == 'Company Manager';
    final colors = Theme.of(context).colorScheme;
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';

    return Drawer(
      child: Column(children: [
        // ── Header ─────────────────────────────────────────────────────
        DrawerHeader(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                colors.primary,
                colors.primary.withValues(alpha: 0.80),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(
                    'assets/images/freshguard_logo_mark.png',
                    width: 28,
                    height: 28,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'FreshGuard AI',
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ]),
              const Spacer(),
              Text(
                name,
                style: TextStyle(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Row(children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _roleLabel(role, isAr),
                    style: TextStyle(
                      color: colors.onPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (facility != null) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      facility,
                      style: TextStyle(
                        color: colors.onPrimary.withValues(alpha: 0.70),
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ]),
            ],
          ),
        ),

        // ── Navigation items ────────────────────────────────────────────
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 6),
            children: [
              _item(
                  context,
                  Icons.dashboard_rounded,
                  isAr ? 'الرئيسية' : 'Home',
                  '/home?role=${Uri.encodeComponent(role)}',
                  isAr: isAr),
              if (!isCompany) ...[
                _divider(isAr ? 'الفحص' : 'Inspection'),
                _item(context, Icons.add_a_photo_rounded,
                    isAr ? 'فحص جديد' : 'New Inspection', '/inspection/new',
                    isAr: isAr),
                _item(
                  context,
                  Icons.history_rounded,
                  isInspector
                      ? (isAr ? 'سجل فحوصاتي' : 'My History')
                      : (isAr ? 'سجل الفحوصات' : 'Inspection History'),
                  '/inspection/history',
                  isAr: isAr,
                ),
              ],
              if (isQuality) ...[
                _divider(isAr ? 'الجودة' : 'Quality'),
                _item(
                    context,
                    Icons.fact_check_rounded,
                    isAr ? 'المراجعات المعلقة' : 'Pending Reviews',
                    '/quality/reviews',
                    isAr: isAr),
                _item(
                    context,
                    Icons.notifications_rounded,
                    isAr ? 'تنبيهات الجودة' : 'Quality Alerts',
                    '/quality/alerts',
                    isAr: isAr),
                _item(
                    context,
                    Icons.history_edu_rounded,
                    isAr ? 'سجل القرارات' : 'Decision History',
                    '/quality/review-history',
                    isAr: isAr),
              ],
              if (isCompany) ...[
                _divider(isAr ? 'الإدارة' : 'Management'),
                _item(
                    context,
                    Icons.bar_chart_rounded,
                    isAr ? 'تحليلات الجودة' : 'Quality Analytics',
                    '/management/analytics',
                    isAr: isAr),
                _item(
                    context,
                    Icons.inventory_2_rounded,
                    isAr ? 'تقرير الإنتاج' : 'Production Report',
                    '/management/production',
                    isAr: isAr),
                _item(context, Icons.delete_outline,
                    isAr ? 'سجل الهالك' : 'Waste Records', '/management/waste',
                    isAr: isAr),
                _item(
                    context,
                    Icons.account_balance_wallet_rounded,
                    isAr ? 'الملخص المالي' : 'Financial Summary',
                    '/management/financial',
                    isAr: isAr),
                _item(context, Icons.smart_toy_rounded,
                    isAr ? 'المساعد الذكي' : 'AI Assistant', '/assistant',
                    isAr: isAr),
              ],
              _divider(isAr ? 'الحساب' : 'Account'),
              _item(context, Icons.person_rounded,
                  isAr ? 'الملف الشخصي' : 'Profile', '/profile',
                  isAr: isAr),
              _item(context, Icons.settings_rounded,
                  isAr ? 'الإعدادات' : 'Settings', '/settings',
                  isAr: isAr),
              _item(context, Icons.info_outline,
                  isAr ? 'عن المشروع' : 'About Project', '/about',
                  isAr: isAr),
              _item(context, Icons.groups_rounded,
                  isAr ? 'فريق المشروع' : 'Project Team', '/team',
                  isAr: isAr),
            ],
          ),
        ),

        // ── Version footer ──────────────────────────────────────────────
        const Divider(height: 1),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text(
            'FreshGuard AI · v0.9.2+12 RC',
            style: TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ),
      ]),
    );
  }

  String _roleLabel(String role, bool isAr) {
    if (!isAr) {
      return switch (role) {
        'Quality Manager' => 'Quality Manager',
        'Company Manager' => 'Company Manager',
        _ => 'Quality Inspector',
      };
    }
    return switch (role) {
      'Quality Manager' => 'مدير الجودة',
      'Company Manager' => 'مدير الشركة',
      _ => 'مفتش الجودة',
    };
  }

  Widget _divider(String label) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
            letterSpacing: 0.8,
          ),
        ),
      );

  Widget _item(
    BuildContext context,
    IconData icon,
    String title,
    String route, {
    required bool isAr,
  }) {
    final currentLocation = GoRouterState.of(context).matchedLocation;
    final routePath = route.split('?').first;
    final isActive = currentLocation == routePath ||
        (routePath != '/home' && currentLocation.startsWith(routePath));
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      child: ListTile(
        leading: Icon(
          icon,
          color: isActive ? colors.primary : AppColors.muted,
          size: 22,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            fontSize: 14,
            color: isActive ? colors.primary : null,
          ),
        ),
        selected: isActive,
        selectedTileColor: colors.primaryContainer.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        dense: true,
        onTap: () {
          Navigator.pop(context);
          // Use go() for root routes, push() for sub-routes.
          if (route.startsWith('/home') ||
              route == '/login' ||
              route == '/splash') {
            context.go(route);
          } else {
            context.push(route);
          }
        },
      ),
    );
  }
}
