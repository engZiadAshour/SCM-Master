class AuthSession {
  const AuthSession(
      {required this.token,
      required this.userId,
      required this.fullName,
      required this.role,
      this.facility});
  final String token;
  final String userId;
  final String fullName;
  final String role;
  final String? facility;

  factory AuthSession.fromApi(Map<String, dynamic> json) {
    final envelope = Map<String, dynamic>.from(json['data'] as Map? ?? json);
    final user =
        Map<String, dynamic>.from(envelope['user'] as Map? ?? const {});
    return AuthSession(
      token: (envelope['token'] ?? envelope['access_token'] ?? '').toString(),
      userId: (user['id'] ?? '').toString(),
      fullName:
          (user['full_name'] ?? user['name'] ?? 'مستخدم FreshGuard').toString(),
      role: normalizeRole((user['role'] ?? 'quality_inspector').toString()),
      facility: user['facility']?.toString(),
    );
  }

  static String normalizeRole(String role) {
    switch (role.toLowerCase()) {
      case 'quality_inspector':
      case 'inspector':
        return 'Inspector';
      case 'quality_manager':
      case 'quality manager':
      case 'manager':
        return 'Quality Manager';
      case 'company_manager':
      case 'company manager':
      case 'executive':
        return 'Company Manager';
      default:
        return 'Inspector';
    }
  }
}
