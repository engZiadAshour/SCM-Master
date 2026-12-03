import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/sync_manager_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_preferences.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/login_view_model.dart';

// ─── Profile ──────────────────────────────────────────────────────────────────

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String _roleLabel(String role, bool isAr) => switch (role) {
        'Quality Manager' => isAr ? 'مدير الجودة' : 'Quality Manager',
        'Company Manager' => isAr ? 'مدير الشركة' : 'Company Manager',
        _ => isAr ? 'مفتش الجودة' : 'Quality Inspector',
      };

  Color _roleColor(String role) => switch (role) {
        'Quality Manager' => AppColors.blue,
        'Company Manager' => AppColors.warning,
        _ => AppColors.primary,
      };

  IconData _roleIcon(String role) => switch (role) {
        'Quality Manager' => Icons.verified_user_outlined,
        'Company Manager' => Icons.business_center_outlined,
        _ => Icons.document_scanner_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final session = vm.session;
    final role = session?.role ?? vm.selectedRole;
    final name = session?.fullName ?? 'مستخدم FreshGuard';
    final facility = session?.facility;
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    final colorScheme = Theme.of(context).colorScheme;

    return AppScaffold(
      title: isAr ? 'الملف الشخصي' : 'Profile',
      subtitle: isAr ? 'بيانات حسابك' : 'Your account details',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        // ── Profile header card ───────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _roleColor(role).withValues(alpha: 0.08),
                _roleColor(role).withValues(alpha: 0.02),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _roleColor(role).withValues(alpha: 0.25)),
          ),
          child: Column(children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 46,
                  backgroundColor: _roleColor(role).withValues(alpha: 0.12),
                  child: Icon(
                    Icons.person_rounded,
                    size: 48,
                    color: _roleColor(role),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: _roleColor(role),
                      shape: BoxShape.circle,
                      border: Border.all(color: colorScheme.surface, width: 2),
                    ),
                    child: Icon(
                      _roleIcon(role),
                      color: Colors.white,
                      size: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: _roleColor(role).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _roleLabel(role, isAr),
                style: TextStyle(
                  color: _roleColor(role),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            if (facility != null && facility.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.business_outlined,
                    size: 14, color: AppColors.muted),
                const SizedBox(width: 5),
                Text(
                  facility,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ]),
            ],
          ]),
        ),

        const SizedBox(height: 20),

        // ── Account details ───────────────────────────────────────────
        _SectionHeader(isAr ? 'بيانات الحساب' : 'Account Details'),
        const SizedBox(height: 10),
        _ProfileCard(children: [
          _ProfileItem(
            icon: Icons.badge_outlined,
            title: isAr ? 'الدور الوظيفي' : 'Role',
            value: _roleLabel(role, isAr),
            valueColor: _roleColor(role),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          _ProfileItem(
            icon: Icons.business_outlined,
            title: isAr ? 'المنشأة' : 'Facility',
            value: facility ??
                (isAr ? 'لم يتم تحديد المنشأة' : 'No facility assigned'),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          _ProfileItem(
            icon: AppConfig.useMockData
                ? Icons.science_outlined
                : Icons.cloud_done_outlined,
            title: isAr ? 'وضع التطبيق' : 'App Mode',
            value: AppConfig.useMockData
                ? (isAr ? 'تجريبي — بيانات محلية' : 'Demo — local data')
                : (isAr ? 'متصل بـ API' : 'Connected to API'),
            valueColor:
                AppConfig.useMockData ? AppColors.warning : AppColors.primary,
          ),
        ]),

        const SizedBox(height: 20),

        // ── Navigation ────────────────────────────────────────────────
        _SectionHeader(isAr ? 'روابط سريعة' : 'Quick Links'),
        const SizedBox(height: 10),
        _ProfileCard(children: [
          _ProfileNavItem(
            icon: Icons.settings_outlined,
            title: isAr ? 'إعدادات التطبيق' : 'App Settings',
            subtitle: isAr
                ? 'اللغة والمظهر والإشعارات'
                : 'Language, theme and notifications',
            onTap: () => context.push('/settings'),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          _ProfileNavItem(
            icon: Icons.info_outline_rounded,
            title: isAr ? 'عن المشروع' : 'About Project',
            subtitle: isAr
                ? 'FreshGuard AI — نظام ذكي لمراقبة الجودة'
                : 'FreshGuard AI — intelligent quality monitoring',
            onTap: () => context.push('/about'),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          _ProfileNavItem(
            icon: Icons.groups_outlined,
            title: isAr ? 'فريق المشروع' : 'Project Team',
            subtitle: isAr
                ? 'التيمات الستة المشاركة في FreshGuard AI'
                : 'The six tracks participating in FreshGuard AI',
            onTap: () => context.push('/team'),
          ),
        ]),

        const SizedBox(height: 20),

        // ── Sign out ──────────────────────────────────────────────────
        Container(
          decoration: BoxDecoration(
            color: AppColors.dangerBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
          ),
          child: ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
            title: Text(
              isAr ? 'تسجيل الخروج' : 'Sign Out',
              style: const TextStyle(
                  color: AppColors.danger, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              isAr ? 'ستنتهي جلستك الحالية' : 'Your current session will end',
              style: const TextStyle(color: AppColors.danger, fontSize: 11),
            ),
            onTap: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(isAr ? 'تسجيل الخروج' : 'Sign Out'),
                  content: Text(isAr
                      ? 'هل تريد تسجيل الخروج من حسابك؟'
                      : 'Are you sure you want to sign out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(isAr ? 'إلغاء' : 'Cancel'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.danger),
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(isAr ? 'خروج' : 'Sign Out'),
                    ),
                  ],
                ),
              );
              if (confirmed != true || !context.mounted) return;
              await context.read<AuthRepository>().logout();
              if (context.mounted) {
                vm.clearSession();
                context.go('/login');
              }
            },
          ),
        ),

        const SizedBox(height: 24),
        const Text(
          'FreshGuard AI · v0.9.2+12 RC',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ]),
    );
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
            letterSpacing: 0.3),
      );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        child: Column(children: children),
      );
}

class _ProfileItem extends StatelessWidget {
  const _ProfileItem({
    required this.icon,
    required this.title,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String title, value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppColors.primary, size: 22),
        title: Text(title,
            style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        subtitle: Text(
          value,
          style: TextStyle(
              fontWeight: FontWeight.w700, color: valueColor, fontSize: 14),
        ),
      );
}

class _ProfileNavItem extends StatelessWidget {
  const _ProfileNavItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isAr = context.read<AppPreferences>().locale.languageCode == 'ar';
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      trailing: Icon(
        isAr ? Icons.arrow_back_ios_rounded : Icons.arrow_forward_ios_rounded,
        size: 14,
        color: AppColors.muted,
      ),
      onTap: onTap,
    );
  }
}

// ─── Settings ─────────────────────────────────────────────────────────────────

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;
  int _pendingDrafts = 0;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshPending());
  }

  Future<void> _refreshPending() async {
    final count = await context.read<SyncManagerService>().pendingCount();
    if (mounted) setState(() => _pendingDrafts = count);
  }

  Future<void> _syncNow(bool isAr) async {
    setState(() => _syncing = true);
    try {
      await context.read<SyncManagerService>().syncPending();
      await _refreshPending();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(isAr
              ? 'اكتملت محاولة مزامنة المسودات.'
              : 'Draft sync attempt completed.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<AppPreferences>();
    final isAr = prefs.locale.languageCode == 'ar';

    return AppScaffold(
      title: isAr ? 'الإعدادات' : 'Settings',
      subtitle: isAr ? 'تخصيص تجربة الاستخدام' : 'Customize your experience',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        // ── Appearance ────────────────────────────────────────────────
        _SectionHeader(isAr ? 'المظهر واللغة' : 'Appearance & Language'),
        const SizedBox(height: 10),
        Card(
          child: Column(children: [
            // Language
            ListTile(
              leading:
                  const Icon(Icons.language_rounded, color: AppColors.primary),
              title: Text(isAr ? 'اللغة' : 'Language'),
              subtitle: Text(
                  isAr ? 'العربية — اضغط للتبديل' : 'English — tap to switch'),
              trailing: Switch(
                value: isAr,
                onChanged: (v) => prefs.setLocale(Locale(v ? 'ar' : 'en')),
              ),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            // Theme
            ListTile(
              leading: Icon(
                _themeIcon(prefs.themeMode),
                color: AppColors.primary,
              ),
              title: Text(isAr ? 'مظهر التطبيق' : 'App Theme'),
              subtitle: Text(_themeLabel(prefs.themeMode, isAr)),
              trailing: DropdownButton<ThemeMode>(
                value: prefs.themeMode,
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text(isAr ? 'تلقائي' : 'System'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text(isAr ? 'فاتح' : 'Light'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Text(isAr ? 'داكن' : 'Dark'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) prefs.setThemeMode(v);
                },
              ),
            ),
          ]),
        ),

        const SizedBox(height: 20),

        // ── Notifications ─────────────────────────────────────────────
        _SectionHeader(isAr ? 'الإشعارات' : 'Notifications'),
        const SizedBox(height: 10),
        Card(
          child: SwitchListTile(
            value: _notifications,
            onChanged: (v) => setState(() => _notifications = v),
            secondary: const Icon(Icons.notifications_outlined,
                color: AppColors.primary),
            title: Text(isAr ? 'تنبيهات الجودة' : 'Quality Alerts'),
            subtitle: Text(isAr
                ? 'استقبال التنبيهات داخل التطبيق'
                : 'Receive alerts within the app'),
          ),
        ),

        const SizedBox(height: 20),

        // ── Offline sync ──────────────────────────────────────────────
        _SectionHeader(isAr ? 'المزامنة والعمل دون اتصال' : 'Sync & Offline'),
        const SizedBox(height: 10),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.cloud_sync_outlined,
                  color: AppColors.primary),
              title: Text(
                  isAr ? 'مسودات بانتظار المزامنة' : 'Drafts Pending Sync'),
              subtitle: Text(
                _pendingDrafts == 0
                    ? (isAr ? 'لا توجد مسودات معلقة' : 'No pending drafts')
                    : '$_pendingDrafts ${isAr ? 'مسودة بانتظار الرفع' : 'draft(s) waiting to upload'}',
              ),
              trailing: _pendingDrafts > 0
                  ? Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        color: AppColors.warningBg,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$_pendingDrafts',
                          style: const TextStyle(
                              color: AppColors.warning,
                              fontWeight: FontWeight.w900,
                              fontSize: 12),
                        ),
                      ),
                    )
                  : null,
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.sync_rounded, color: AppColors.primary),
              title: Text(isAr ? 'مزامنة الآن' : 'Sync Now'),
              subtitle: Text(
                AppConfig.useMockData
                    ? (isAr
                        ? 'الوضع التجريبي لا يرفع للخادم'
                        : 'Demo mode does not upload to server')
                    : (isAr
                        ? 'رفع المسودات المحلية يدويًا'
                        : 'Manually upload local drafts'),
              ),
              trailing: _syncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : IconButton(
                      icon: const Icon(Icons.upload_rounded),
                      onPressed:
                          AppConfig.useMockData ? null : () => _syncNow(isAr),
                      color: AppColors.primary,
                    ),
            ),
          ]),
        ),

        const SizedBox(height: 20),

        // ── App info ──────────────────────────────────────────────────
        _SectionHeader(isAr ? 'معلومات التطبيق' : 'App Information'),
        const SizedBox(height: 10),
        Card(
          child: Column(children: [
            _InfoTile(
              icon: Icons.info_outline_rounded,
              title: isAr ? 'الإصدار' : 'Version',
              value: 'v0.9.2+12 RC',
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _InfoTile(
              icon: AppConfig.useMockData
                  ? Icons.science_outlined
                  : Icons.cloud_done_outlined,
              title: isAr ? 'وضع التشغيل' : 'Running Mode',
              value: AppConfig.useMockData
                  ? (isAr ? 'تجريبي (Mock)' : 'Demo (Mock)')
                  : (isAr ? 'API حقيقي' : 'Real API'),
              valueColor:
                  AppConfig.useMockData ? AppColors.warning : AppColors.primary,
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _InfoTile(
              icon: Icons.eco_rounded,
              title: isAr ? 'اسم التطبيق' : 'App Name',
              value: 'FreshGuard AI',
            ),
          ]),
        ),

        const SizedBox(height: 28),
        const Text(
          'FreshGuard AI · v0.9.2+12 RC\nجميع البيانات تجريبية ما لم يتم ربط الخادم',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.6),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  IconData _themeIcon(ThemeMode mode) => switch (mode) {
        ThemeMode.light => Icons.light_mode_rounded,
        ThemeMode.dark => Icons.dark_mode_rounded,
        ThemeMode.system => Icons.brightness_auto_rounded,
      };

  String _themeLabel(ThemeMode mode, bool isAr) => switch (mode) {
        ThemeMode.light => isAr ? 'الوضع الفاتح' : 'Light mode',
        ThemeMode.dark => isAr ? 'الوضع الداكن' : 'Dark mode',
        ThemeMode.system => isAr ? 'حسب إعداد الجهاز' : 'Follow device setting',
      };
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String title, value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppColors.primary, size: 22),
        title: Text(title,
            style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        subtitle: Text(
          value,
          style: TextStyle(
              fontWeight: FontWeight.w700, color: valueColor, fontSize: 13),
        ),
      );
}
