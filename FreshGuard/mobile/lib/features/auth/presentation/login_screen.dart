import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_preferences.dart';
import 'login_view_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    final prefs = context.watch<AppPreferences>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          // ── Background gradient ──────────────────────────────────────
          Container(
            height: MediaQuery.of(context).size.height * 0.38,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // ── Top controls ─────────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            right: 16,
            left: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _QuickToggle(
                  icon: Icons.language_rounded,
                  label: isAr ? 'EN' : 'ع',
                  onTap: () => prefs.setLocale(
                    isAr ? const Locale('en') : const Locale('ar'),
                  ),
                ),
                const SizedBox(width: 8),
                _QuickToggle(
                  icon: _themeIcon(prefs.themeMode),
                  onTap: () => prefs.setThemeMode(_nextTheme(prefs.themeMode)),
                ),
              ],
            ),
          ),

          // ── Main content ─────────────────────────────────────────────
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: Consumer<LoginViewModel>(
                        builder: (context, vm, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // ── Logo card ────────────────────────────────
                            Center(
                              child: Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primaryDark
                                          .withValues(alpha: 0.25),
                                      blurRadius: 24,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(22),
                                  child: Image.asset(
                                    'assets/images/freshguard_logo.png',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // ── Title ────────────────────────────────────
                            Text(
                              isAr
                                  ? 'أهلًا بك في FreshGuard'
                                  : 'Welcome to FreshGuard',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isAr
                                  ? 'سجّل الدخول لإدارة فحوصات الجودة والإنتاج'
                                  : 'Sign in to manage quality inspections',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: AppColors.muted,
                                  height: 1.5,
                                  fontSize: 13),
                            ),

                            const SizedBox(height: 28),

                            // ── Form card ────────────────────────────────
                            Container(
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                color: colorScheme.surface,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: AppColors.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 20,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Email
                                  _FieldLabel(
                                      isAr ? 'البريد الإلكتروني' : 'Email'),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _email,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      hintText: 'name@company.com',
                                      prefixIcon:
                                          Icon(Icons.mail_outline_rounded),
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // Password
                                  _FieldLabel(
                                      isAr ? 'كلمة المرور' : 'Password'),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _password,
                                    obscureText: _obscure,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) =>
                                        _doLogin(vm, isAr: isAr),
                                    decoration: InputDecoration(
                                      hintText: isAr
                                          ? 'أدخل كلمة المرور'
                                          : 'Enter your password',
                                      prefixIcon:
                                          const Icon(Icons.lock_outline),
                                      suffixIcon: IconButton(
                                        tooltip: _obscure
                                            ? (isAr ? 'إظهار' : 'Show')
                                            : (isAr ? 'إخفاء' : 'Hide'),
                                        onPressed: () => setState(
                                            () => _obscure = !_obscure),
                                        icon: Icon(_obscure
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // Role selector (mock only)
                                  _FieldLabel(
                                    AppConfig.useMockData
                                        ? (isAr
                                            ? 'نوع الحساب — للمعاينة التجريبية'
                                            : 'Account type — demo preview')
                                        : (isAr
                                            ? 'الصلاحيات تُحدَّد من حسابك على الخادم'
                                            : 'Permissions come from your server account'),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    decoration: BoxDecoration(
                                      border:
                                          Border.all(color: AppColors.border),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 2),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: vm.selectedRole,
                                        isExpanded: true,
                                        icon: const Icon(
                                            Icons.keyboard_arrow_down_rounded),
                                        items: [
                                          DropdownMenuItem(
                                            value: 'Inspector',
                                            child: Row(children: [
                                              const Icon(
                                                  Icons
                                                      .document_scanner_outlined,
                                                  color: AppColors.primary,
                                                  size: 18),
                                              const SizedBox(width: 10),
                                              Text(isAr
                                                  ? 'مفتش الجودة'
                                                  : 'Quality Inspector'),
                                            ]),
                                          ),
                                          DropdownMenuItem(
                                            value: 'Quality Manager',
                                            child: Row(children: [
                                              const Icon(
                                                  Icons.verified_user_outlined,
                                                  color: AppColors.blue,
                                                  size: 18),
                                              const SizedBox(width: 10),
                                              Text(isAr
                                                  ? 'مدير الجودة'
                                                  : 'Quality Manager'),
                                            ]),
                                          ),
                                          DropdownMenuItem(
                                            value: 'Company Manager',
                                            child: Row(children: [
                                              const Icon(
                                                  Icons
                                                      .business_center_outlined,
                                                  color: AppColors.warning,
                                                  size: 18),
                                              const SizedBox(width: 10),
                                              Text(isAr
                                                  ? 'مدير الشركة'
                                                  : 'Company Manager'),
                                            ]),
                                          ),
                                        ],
                                        onChanged: AppConfig.useMockData
                                            ? (v) {
                                                if (v != null) {
                                                  vm.setRole(v);
                                                }
                                              }
                                            : null,
                                      ),
                                    ),
                                  ),

                                  // Role description chip
                                  const SizedBox(height: 10),
                                  _RoleDescriptionChip(
                                      role: vm.selectedRole, isAr: isAr),

                                  // Error
                                  if (vm.errorMessage != null) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.dangerBg,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: AppColors.danger
                                                .withValues(alpha: 0.4)),
                                      ),
                                      child: Row(children: [
                                        const Icon(Icons.error_outline,
                                            color: AppColors.danger, size: 18),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            vm.errorMessage!,
                                            style: const TextStyle(
                                                color: AppColors.danger,
                                                fontSize: 13),
                                          ),
                                        ),
                                      ]),
                                    ),
                                  ],
                                  const SizedBox(height: 20),

                                  // Submit button
                                  ElevatedButton(
                                    onPressed: vm.isLoading
                                        ? null
                                        : () => _doLogin(vm, isAr: isAr),
                                    child: vm.isLoading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            isAr ? 'تسجيل الدخول' : 'Sign In'),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Mode notice
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppConfig.useMockData
                                    ? AppColors.warningBg
                                    : AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(children: [
                                const Icon(
                                  Icons.science_outlined,
                                  size: 16,
                                  color: AppColors.warning,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    AppConfig.useMockData
                                        ? (isAr
                                            ? 'وضع تجريبي: البيانات محلية، لا اتصال بخادم.'
                                            : 'Demo mode: local data, no server connection.')
                                        : (isAr
                                            ? 'متصل بـ API — أدخل بياناتك الحقيقية.'
                                            : 'Connected to API — enter your real credentials.'),
                                    // ignore: prefer_const_constructors
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppConfig.useMockData
                                          ? AppColors.warning
                                          : AppColors.primary,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ]),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _doLogin(LoginViewModel vm, {required bool isAr}) async {
    final ok = await vm.login(_email.text, _password.text);
    if (ok && mounted) {
      context.go('/home?role=${Uri.encodeComponent(vm.selectedRole)}');
    }
  }

  IconData _themeIcon(ThemeMode mode) => switch (mode) {
        ThemeMode.light => Icons.light_mode_rounded,
        ThemeMode.dark => Icons.dark_mode_rounded,
        ThemeMode.system => Icons.brightness_auto_rounded,
      };

  ThemeMode _nextTheme(ThemeMode current) => switch (current) {
        ThemeMode.light => ThemeMode.dark,
        ThemeMode.dark => ThemeMode.system,
        ThemeMode.system => ThemeMode.light,
      };
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted),
      );
}

class _QuickToggle extends StatelessWidget {
  const _QuickToggle({required this.icon, this.label, required this.onTap});
  final IconData icon;
  final String? label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: Colors.white, size: 16),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(label!,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12)),
            ],
          ]),
        ),
      );
}

class _RoleDescriptionChip extends StatelessWidget {
  const _RoleDescriptionChip({required this.role, required this.isAr});
  final String role;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final (icon, label, color) = switch (role) {
      'Quality Manager' => (
          Icons.verified_user_outlined,
          isAr
              ? 'يراجع الحالات المُحالة ويتخذ القرار البشري'
              : 'Reviews flagged cases and makes human decisions',
          AppColors.blue,
        ),
      'Company Manager' => (
          Icons.business_center_outlined,
          isAr
              ? 'يتابع مؤشرات الأداء والتقارير المالية'
              : 'Monitors performance KPIs and financial reports',
          AppColors.warning,
        ),
      _ => (
          Icons.document_scanner_outlined,
          isAr
              ? 'ينفذ الفحوصات ويرفع صور المنتجات'
              : 'Runs inspections and uploads product images',
          AppColors.primary,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 15),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
                fontSize: 11, color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ]),
    );
  }
}
