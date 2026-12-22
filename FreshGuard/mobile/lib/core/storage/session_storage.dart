import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionStorage {
  SessionStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  static const _tokenKey = 'freshguard.access_token';
  static const _roleKey = 'freshguard.user_role';
  static const _nameKey = 'freshguard.user_name';
  static const _facilityKey = 'freshguard.facility';

  Future<void> save(
      {required String token,
      required String role,
      required String name,
      String? facility}) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _roleKey, value: role);
    await _storage.write(key: _nameKey, value: name);
    if (facility == null) {
      await _storage.delete(key: _facilityKey);
    } else {
      await _storage.write(key: _facilityKey, value: facility);
    }
  }

  Future<String?> readToken() => _storage.read(key: _tokenKey);
  Future<String?> readRole() => _storage.read(key: _roleKey);
  Future<String?> readName() => _storage.read(key: _nameKey);
  Future<String?> readFacility() => _storage.read(key: _facilityKey);
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _roleKey);
    await _storage.delete(key: _nameKey);
    await _storage.delete(key: _facilityKey);
  }
}
