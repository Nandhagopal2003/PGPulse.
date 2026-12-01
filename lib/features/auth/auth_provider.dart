import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw StateError('SharedPreferences must be overridden at startup.');
});

abstract final class SessionKeys {
  static const phone = 'session_phone';
  static const name = 'session_name';
  static const role = 'session_role';
}

final authProvider = NotifierProvider<AuthNotifier, AppUser?>(AuthNotifier.new);

Future<void> clearPersistedDemoSession(SharedPreferences prefs) async {
  await prefs.remove(SessionKeys.phone);
  await prefs.remove(SessionKeys.name);
  await prefs.remove(SessionKeys.role);
}

class AuthNotifier extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final phone = prefs.getString(SessionKeys.phone);
    final name = prefs.getString(SessionKeys.name);
    final roleName = prefs.getString(SessionKeys.role);
    if (phone == null || name == null || roleName == null) {
      return null;
    }
    for (final role in UserRole.values) {
      if (role.name == roleName) {
        return AppUser(name: name, phone: phone, role: role);
      }
    }
    return null;
  }

  Future<void> login(AppUser user) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(SessionKeys.phone, user.phone);
    await prefs.setString(SessionKeys.name, user.name);
    await prefs.setString(SessionKeys.role, user.role.name);
    state = user;
  }

  Future<void> logout() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await clearPersistedDemoSession(prefs);
    state = null;
  }
}
