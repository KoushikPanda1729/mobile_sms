import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import 'api_client.dart';
import 'school_repository.dart';

const _store = FlutterSecureStorage();
const _key = 'session';

/// Keeps the login in the phone's secure storage (Keychain / Keystore) so the app stays signed in after a restart.
Future<void> saveSession(String token, Role role, Map<String, dynamic> user) async {
  try {
    await _store.write(key: _key, value: jsonEncode({'token': token, 'role': role.name, 'user': user}));
  } catch (_) {}
}

Future<void> clearSession() async {
  ApiClient.instance.token = null;
  try {
    await _store.delete(key: _key);
  } catch (_) {}
}

/// Returns the signed-in user if a saved session is still valid, otherwise null (and clears it).
Future<AppUser?> restoreSession() async {
  try {
    final raw = await _store.read(key: _key);
    if (raw == null) return null;
    final saved = jsonDecode(raw) as Map<String, dynamic>;
    final role = Role.values.byName(saved['role'] as String);
    final user = saved['user'] as Map<String, dynamic>;
    ApiClient.instance.token = saved['token'] as String;
    final error = role == Role.parent
        ? await loadParentSession(user['student'] as Map<String, dynamic>)
        : await loadTeacherSession(user['staff'] as Map<String, dynamic>);
    if (error != null) throw ApiException(error);
    return AppUser(name: role == Role.parent ? "${kMyChild.name}'s Parent" : kClassTeacher, role: role);
  } catch (_) {
    await clearSession();
    return null;
  }
}
