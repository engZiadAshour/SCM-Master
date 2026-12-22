import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_preferences.dart';

class UnauthorizedScreen extends StatelessWidget {
  const UnauthorizedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<AppPreferences>().locale.languageCode == 'ar';
    final canPop = GoRouter.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: canPop
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: isAr ? 'رجوع' : 'Back',
                onPressed: () => context.pop(),
              )
            : null,
        actions: [
          IconButton(
            icon: Icon(isAr ? Icons.language_rounded : Icons.language_rounded),
            tooltip: isAr ? 'Switch to English' : 'التبديل للعربية',
            onPressed: () {
              context.read<AppPreferences>().setLocale(
                    isAr ? const Locale('en') : const Locale('ar'),
                  );
            },
          ),
          IconButton(
            icon: Icon(_themeIcon(context.watch<AppPreferences>().themeMode)),
            tooltip: isAr ? 'تغيير المظهر' : 'Change theme',
            onPressed: () {
              final prefs = context.read<AppPreferences>();
              prefs.setThemeMode(_nextTheme(prefs.themeMode));
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Icon ───────────────────────────────────────────────
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.3),
                        width: 2),
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    size: 50,
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(height: 28),

                // ── Title ──────────────────────────────────────────────
                Text(
                  isAr ? 'غير مصرح بالوصول' : 'Access Denied',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isAr
                      ? 'حسابك لا يمتلك صلاحية فتح هذه الشاشة.\nتواصل مع مسؤول النظام إذا كنت تعتقد أن هذا خطأ.'
                      : 'Your account does not have permission to access this screen.\nContact the system administrator if you believe this is an error.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.muted,
                    height: 1.6,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    isAr
                        ? 'تحقق الصلاحيات مسؤولية الـ Backend.\nإخفاء الشاشة هنا مجرد طبقة UX إضافية.'
                        : 'Permission verification is Backend responsibility.\nHiding screens here is just an additional UX layer.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: AppColors.danger, fontSize: 11, height: 1.5),
                  ),
                ),
                const SizedBox(height: 32),

                // ── Actions ────────────────────────────────────────────
                FilledButton.icon(
                  onPressed: () => context.go('/home'),
                  icon: const Icon(Icons.home_rounded),
                  label: Text(isAr ? 'العودة للرئيسية' : 'Back to Home'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => context.go('/login'),
                  icon: const Icon(Icons.switch_account_outlined),
                  label: Text(isAr
                      ? 'تسجيل الدخول بحساب آخر'
                      : 'Login with another account'),
                ),
                if (canPop) ...[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: Text(isAr ? 'رجوع للصفحة السابقة' : 'Go back'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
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
