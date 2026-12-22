import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/network/api_client.dart';
import 'core/network/websocket_live_feed_service.dart';
import 'core/services/sync_bootstrap.dart';
import 'core/services/sync_manager_service.dart';
import 'core/storage/session_storage.dart';
import 'core/theme/app_preferences.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/login_view_model.dart';
import 'features/inspection/data/inspection_repository.dart';
import 'features/inspection/presentation/inspection_view_model.dart';
import 'features/management/data/management_repository.dart';
import 'features/management/presentation/executive_view_models.dart';
import 'features/quality/data/batch_repository.dart';
import 'features/quality/data/quality_review_repository.dart';
import 'features/quality/presentation/batch_details_view_model.dart';
import 'features/quality/presentation/quality_review_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint(
        'FreshGuard Flutter framework error: ${details.exceptionAsString()}');
  };

  ErrorWidget.builder = (details) => const Material(
        color: Color(0xFFF5F7F4),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.warning_amber_rounded,
                    size: 48, color: Color(0xFFB74438)),
                SizedBox(height: 12),
                Text(
                  'حدث خطأ في عرض هذه الشاشة',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 6),
                Text(
                  'ارجع خطوة للخلف أو أعد فتح الشاشة. '
                  'إذا تكرر الخطأ، تواصل مع الدعم الفني.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );

  final appPreferences = AppPreferences();
  // Load saved language/theme before the first frame to avoid an Arabic/light
  // flash when the user previously selected English or Dark mode.
  try {
    await appPreferences.load();
  } catch (error, stackTrace) {
    debugPrint('Unable to restore app preferences: $error\n$stackTrace');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppPreferences>.value(value: appPreferences),
        Provider<SessionStorage>(create: (_) => SessionStorage()),
        ProxyProvider<SessionStorage, ApiClient>(
          update: (_, storage, __) => ApiClient(sessionStorage: storage),
        ),
        ProxyProvider<SessionStorage, WebSocketLiveFeedService>(
          update: (_, storage, __) => WebSocketLiveFeedService(storage),
          dispose: (_, service) => service.dispose(),
        ),
        ProxyProvider2<ApiClient, SessionStorage, AuthRepository>(
          update: (_, api, storage, __) => AuthRepository(api, storage),
        ),
        ChangeNotifierProxyProvider2<AuthRepository, ApiClient, LoginViewModel>(
          create: (context) => LoginViewModel(
            context.read<AuthRepository>(),
            context.read<ApiClient>(),
          ),
          update: (_, repository, api, vm) {
            final model = vm ?? LoginViewModel(repository, api);
            model.updateRepository(repository);
            return model;
          },
        ),
        ProxyProvider<ApiClient, InspectionRepository>(
          update: (_, api, __) => InspectionRepository(api),
        ),
        ProxyProvider<InspectionRepository, SyncManagerService>(
          update: (_, repo, __) => SyncManagerService(repo),
          dispose: (_, service) => service.dispose(),
        ),
        ChangeNotifierProxyProvider2<InspectionRepository, ApiClient,
            InspectionViewModel>(
          create: (context) => InspectionViewModel(
            context.read<InspectionRepository>(),
            context.read<ApiClient>(),
          ),
          update: (_, repository, api, vm) {
            final model = vm ?? InspectionViewModel(repository, api);
            model.updateRepository(repository);
            return model;
          },
        ),
        ProxyProvider<ApiClient, QualityReviewRepository>(
          update: (_, api, __) => QualityReviewRepository(api),
        ),
        ChangeNotifierProxyProvider2<QualityReviewRepository, ApiClient,
            QualityReviewViewModel>(
          create: (context) => QualityReviewViewModel(
            context.read<QualityReviewRepository>(),
            context.read<ApiClient>(),
          ),
          update: (_, repository, api, vm) {
            final model = vm ?? QualityReviewViewModel(repository, api);
            model.updateRepository(repository);
            return model;
          },
        ),
        ProxyProvider<ApiClient, BatchRepository>(
          update: (_, api, __) => BatchRepository(api),
        ),
        ChangeNotifierProxyProvider2<BatchRepository, ApiClient,
            BatchDetailsViewModel>(
          create: (context) => BatchDetailsViewModel(
            context.read<BatchRepository>(),
            context.read<ApiClient>(),
          ),
          update: (_, repository, api, vm) {
            final model = vm ?? BatchDetailsViewModel(repository, api);
            model.updateRepository(repository);
            return model;
          },
        ),
        ProxyProvider<ApiClient, ManagementRepository>(
          update: (_, api, __) => ManagementRepository(api),
        ),
        ChangeNotifierProxyProvider2<ManagementRepository, ApiClient,
            ExecutiveAnalyticsViewModel>(
          create: (context) => ExecutiveAnalyticsViewModel(
            context.read<ManagementRepository>(),
            context.read<ApiClient>(),
          ),
          update: (_, repository, api, vm) {
            final model = vm ?? ExecutiveAnalyticsViewModel(repository, api);
            model.updateRepository(repository);
            return model;
          },
        ),
        ChangeNotifierProxyProvider2<ManagementRepository, ApiClient,
            AiAssistantViewModel>(
          create: (context) => AiAssistantViewModel(
            context.read<ManagementRepository>(),
            context.read<ApiClient>(),
          ),
          update: (_, repository, api, vm) {
            final model = vm ?? AiAssistantViewModel(repository, api);
            model.updateRepository(repository);
            return model;
          },
        ),
      ],
      child: const SyncBootstrap(child: FreshGuardApp()),
    ),
  );
}
