import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/app_models.dart';

/// Who is logged in. Kept in encrypted storage (bonus):
/// iOS Keychain / Android KeyStore via flutter_secure_storage.
/// So after a restart the user does not have to log in again.
class SessionStorage {
  static const roleKey = 'session_role';
  static const emailKey = 'session_email';

  final FlutterSecureStorage _storage;
  SessionStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  Future<void> save(Role role, String email) async {
    await _storage.write(key: roleKey, value: role.name);
    await _storage.write(key: emailKey, value: email);
  }

  /// The saved session, or null if nobody is logged in.
  Future<({Role role, String email})?> load() async {
    try {
      final roleName = await _storage.read(key: roleKey);
      final email = await _storage.read(key: emailKey);
      if (roleName == null || email == null) return null;
      final role = Role.values.byName(roleName);
      if (role == Role.guest) return null;
      return (role: role, email: email);
    } catch (_) {
      // Storage not available (or broken value): just show the login.
      return null;
    }
  }

  Future<void> clear() => _storage.deleteAll();
}
