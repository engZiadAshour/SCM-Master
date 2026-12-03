import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/storage/session_storage.dart';
import 'core/theme/app_preferences.dart';
import 'core/theme/app_theme.dart';
import 'features/about/presentation/about_screens.dart';
import 'features/auth/data/auth_session.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/common/presentation/splash_screen.dart';
import 'features/common/presentation/unauthorized_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/inspection/data/inspection_model.dart';
import 'features/inspection/presentation/inspection_flow_screens.dart';
import 'features/inspection/presentation/live_inspection_screen.dart';
import 'features/inspection/presentation/video_inspection_screen.dart';
import 'features/management/presentation/management_screens.dart';
import 'features/profile/presentation/profile_screens.dart';
import 'features/quality/presentation/quality_screens.dart';

// One shared storage instance for router redirects — creating a fresh
// SessionStorage per redirect hit was wasteful secure-storage reads.
final _sessionStorage = SessionStorage();

class FreshGuardApp extends StatelessWidget {
  const FreshGuardApp({super.key});

  static final _router = GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) async {
      final location = state.matchedLocation;

      // Public routes — always accessible.
      if (location == '/splash' ||
          location == '/login' ||
          location == '/unauthorized') {
        return null;
      }

      // Require a valid session for all other routes.
      final token = await _sessionStorage.readToken();
      if (token == null || token.isEmpty) return '/login';

      final role =
          AuthSession.normalizeRole(await _sessionStorage.readRole() ?? '');

      // Keep the role query param in sync with the stored role.
      if (location == '/home' &&
          AuthSession.normalizeRole(
                state.uri.queryParameters['role'] ?? '',
              ) !=
              role) {
        return '/home?role=${Uri.encodeComponent(role)}';
      }

      final isCompanyOnly =
          location.startsWith('/management') || location == '/assistant';
      final isQualityOnly = location.startsWith('/quality');
      final isInspectionCreation = const {
        '/inspection/new',
        '/inspection/capture',
        '/inspection/preview',
        '/inspection/processing',
        '/inspection/video',
        '/inspection/live',
      }.contains(location);

      if (isCompanyOnly && role != 'Company Manager') return '/unauthorized';
      if (isQualityOnly && role != 'Quality Manager') return '/unauthorized';
      if (isInspectionCreation && role == 'Company Manager') {
        return '/unauthorized';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(
          path: '/unauthorized',
          builder: (_, __) => const UnauthorizedScreen()),
      GoRoute(
        path: '/home',
        builder: (_, state) =>
            HomeScreen(role: state.uri.queryParameters['role'] ?? 'Inspector'),
      ),
      GoRoute(
          path: '/inspection/new',
          builder: (_, __) => const NewInspectionScreen()),
      GoRoute(
        path: '/inspection/capture',
        builder: (_, state) => CaptureImageScreen(
          mode: state.uri.queryParameters['mode'] ?? 'any',
        ),
      ),
      GoRoute(
          path: '/inspection/preview',
          builder: (_, __) => const ImagePreviewScreen()),
      GoRoute(
          path: '/inspection/video',
          builder: (_, __) => const VideoInspectionScreen()),
      GoRoute(
          path: '/inspection/live',
          builder: (_, __) => const LiveInspectionScreen()),
      GoRoute(
          path: '/inspection/processing',
          builder: (_, __) => const ProcessingScreen()),
      GoRoute(
          path: '/inspection/result',
          builder: (_, __) => const InspectionResultScreen()),
      GoRoute(
          path: '/inspection/history',
          builder: (_, __) => const InspectionHistoryScreen()),
      GoRoute(
        path: '/inspection/details',
        builder: (_, state) => InspectionDetailsScreen(
          inspection: state.extra is InspectionModel
              ? state.extra as InspectionModel
              : null,
        ),
      ),
      GoRoute(
          path: '/quality/reviews',
          builder: (_, __) => const PendingReviewsScreen()),
      GoRoute(
        path: '/quality/review',
        builder: (_, state) => ReviewDetailsScreen(
          inspection: state.extra is InspectionModel
              ? state.extra as InspectionModel
              : null,
        ),
      ),
      GoRoute(
          path: '/quality/review-history',
          builder: (_, __) => const ReviewHistoryScreen()),
      GoRoute(
          path: '/quality/alerts',
          builder: (_, __) => const QualityAlertsScreen()),
      GoRoute(
          path: '/management/production',
          builder: (_, __) => const ProductionReportScreen()),
      GoRoute(
          path: '/management/analytics',
          builder: (_, __) => const QualityAnalyticsScreen()),
      GoRoute(
          path: '/management/waste',
          builder: (_, __) => const WasteRecordsScreen()),
      GoRoute(
          path: '/management/financial',
          builder: (_, __) => const FinancialSummaryScreen()),
      GoRoute(
        path: '/management/batch',
        builder: (_, state) => BatchDetailsScreen(
          batchId: state.uri.queryParameters['batchId'] ?? 'B-2026-104',
        ),
      ),
      GoRoute(
          path: '/assistant', builder: (_, __) => const AiAssistantScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/about', builder: (_, __) => const AboutProjectScreen()),
      GoRoute(path: '/team', builder: (_, __) => const ProjectTeamScreen()),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<AppPreferences>();
    return MaterialApp.router(
      title: 'FreshGuard AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: preferences.themeMode,
      locale: preferences.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: preferences.locale.languageCode == 'ar'
            ? TextDirection.rtl
            : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      routerConfig: _router,
    );
  }
}
