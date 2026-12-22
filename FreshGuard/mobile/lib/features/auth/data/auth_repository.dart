import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/storage/session_storage.dart';
import 'auth_session.dart';

class AuthRepository {
  AuthRepository(this._api, this._storage);

  final ApiClient _api;
  final SessionStorage _storage;

  Future<AuthSession> login({
    required String email,
    required String password,
    required String mockRole,
  }) async {
    late final AuthSession session;

    if (AppConfig.useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      session = AuthSession(
        token: 'mock-token-${DateTime.now().millisecondsSinceEpoch}',
        userId: 'DEMO-001',
        fullName: mockRole == 'Quality Manager'
            ? 'منى حسن'
            : mockRole == 'Company Manager'
                ? 'مؤمن سليم'
                : 'مؤمن أحمد ',
        role: mockRole,
        facility: 'منشأة النيل للفرز الزراعي',
      );
    } else {
      final response = await _api.dio.post(
        ApiEndpoints.authLogin,
        data: {'email': email, 'password': password},
      );
      if (response.data is! Map) {
        throw const FormatException('Invalid login response');
      }
      session =
          AuthSession.fromApi(Map<String, dynamic>.from(response.data as Map));
      if (session.token.isEmpty) {
        throw const FormatException('The API response did not include a token');
      }
    }

    await _storage.save(
      token: session.token,
      role: session.role,
      name: session.fullName,
      facility: session.facility,
    );
    return session;
  }

  Future<void> logout() => _storage.clear();

  Future<AuthSession?> restoreSession() async {
    final token = await _storage.readToken();
    final role = await _storage.readRole();
    if (token == null || role == null) return null;
    return AuthSession(
      token: token,
      userId: '',
      fullName: await _storage.readName() ?? 'مستخدم FreshGuard',
      role: AuthSession.normalizeRole(role),
      facility: await _storage.readFacility(),
    );
  }
}
