import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';
import '../data/auth_session.dart';

class LoginViewModel extends ChangeNotifier {
  LoginViewModel(this._repository, this._api);
  AuthRepository _repository;
  final ApiClient _api;
  bool isLoading = false;
  String? errorMessage;
  String selectedRole = 'Inspector';
  AuthSession? session;

  void updateRepository(AuthRepository repository) => _repository = repository;
  void setRole(String value) {
    selectedRole = value;
    notifyListeners();
  }

  void clearSession() {
    session = null;
    notifyListeners();
  }

  Future<AuthSession?> restoreSession() async {
    session = await _repository.restoreSession();
    if (session != null) selectedRole = session!.role;
    notifyListeners();
    return session;
  }

  Future<bool> login(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      errorMessage = 'اكتب البريد الإلكتروني وكلمة المرور.';
      notifyListeners();
      return false;
    }
    if (!email.trim().contains('@')) {
      errorMessage = 'اكتب بريدًا إلكترونيًا صحيحًا.';
      notifyListeners();
      return false;
    }
    // Backend v1.0 ships no authentication at all — state it honestly
    // instead of posting to a login route that does not exist.
    if (!AppConfig.useMockData && !AppConfig.supportsAuth) {
      errorMessage = 'تسجيل الدخول غير متاح في الخادم الحالي '
          '(Backend v1.0 لا يوفر مصادقة بعد). استخدم وضع التجريبي '
          'لاستعراض الأدوار حتى تتوفر المصادقة.';
      notifyListeners();
      return false;
    }
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      session = await _repository.login(
          email: email.trim(), password: password, mockRole: selectedRole);
      selectedRole = session!.role;
      return true;
    } on DioException catch (error) {
      errorMessage = _api.messageFor(error);
      return false;
    } on FormatException {
      errorMessage =
          'استجابة تسجيل الدخول من الخادم غير مطابقة للعقد المتفق عليه.';
      return false;
    } catch (_) {
      errorMessage = 'تعذر تسجيل الدخول. تحقق من البيانات أو الاتصال بالسيرفر.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
