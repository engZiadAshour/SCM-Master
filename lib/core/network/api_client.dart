import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../network/api_response.dart';
import '../storage/session_storage.dart';

class ApiClient {
  ApiClient({SessionStorage? sessionStorage})
      : _sessionStorage = sessionStorage ?? SessionStorage() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        headers: const {'Accept': 'application/json'},
        responseType: ResponseType.json,
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _sessionStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            await _sessionStorage.clear();
          }
          handler.next(error);
        },
      ),
    );
  }

  final SessionStorage _sessionStorage;
  late final Dio dio;

  String messageFor(DioException error) {
    if (!AppConfig.useMockData && !AppConfig.hasConfiguredApiUrl) {
      return 'عنوان API غير مضبوط. '
          'شغّل التطبيق مع API_BASE_URL الصحيح بعد استلام عنوان الخادم.';
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'انتهت مهلة الاتصال. حاول مرة أخرى.';
      case DioExceptionType.connectionError:
        return 'تعذر الاتصال بالخادم. تحقق من الشبكة وعنوان الـ API.';
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        if (status == 401) {
          return 'انتهت الجلسة أو بيانات الدخول غير صحيحة.';
        }
        if (status == 403) {
          return 'ليس لديك صلاحية لتنفيذ هذا الإجراء.';
        }
        // Backend v1.0 sends `{"error": "..."}` on 400/404/500 — surface the
        // server's own message instead of a generic one.
        final serverMessage = ApiEnvelope.errorMessage(error.response?.data);
        if (serverMessage != null) {
          return serverMessage;
        }
        if (status == 404) {
          return 'البيانات المطلوبة غير موجودة.';
        }
        if (status != null && status >= 500) {
          return 'حدث خطأ في الخادم. حاول لاحقًا.';
        }
        return 'تعذر إتمام الطلب (${status ?? 'HTTP'}).';
      default:
        return 'حدث خطأ غير متوقع أثناء الاتصال.';
    }
  }
}
