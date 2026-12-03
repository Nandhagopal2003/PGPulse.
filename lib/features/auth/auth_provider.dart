import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw StateError('SharedPreferences must be overridden at startup.');
});

abstract final class SessionKeys {
  static const phone = 'session_phone';
  static const name = 'session_name';
  static const role = 'session_role';
  static const wardenInvitationId = 'session_warden_invitation_id';
}

final authProvider = NotifierProvider<AuthNotifier, AppUser?>(AuthNotifier.new);
final demoAccountsProvider =
    NotifierProvider<DemoAccountsNotifier, List<DemoAccount>>(
      DemoAccountsNotifier.new,
    );

class DemoAccountsNotifier extends Notifier<List<DemoAccount>> {
  @override
  List<DemoAccount> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    try {
      return decodeDemoAccounts(prefs.getString(demoAccountsStorageKey));
    } on FormatException catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'local demo accounts',
          context: ErrorDescription(
            'while reading saved demo accounts; using the built-in demo accounts',
          ),
        ),
      );
      return demoAccounts;
    }
  }

  Future<void> add(DemoAccount account) async {
    final normalizedEmail = account.email?.trim().toLowerCase();
    if (state.any(
      (existing) =>
          existing.phone == account.phone ||
          (normalizedEmail != null &&
              existing.email?.trim().toLowerCase() == normalizedEmail),
    )) {
      throw StateError('An account already uses that phone or email.');
    }

    final next = [...state, account];
    final prefs = ref.read(sharedPreferencesProvider);
    final saved = await prefs.setString(
      demoAccountsStorageKey,
      jsonEncode(next.map((item) => item.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('Could not save the local demo account.');
    }
    state = next;
  }

  Future<void> removeWarden(String phone) async {
    final account = state.where((item) => item.phone == phone).firstOrNull;
    if (account == null) {
      return;
    }
    if (account.role != UserRole.warden) {
      throw StateError('Only a Warden account can be removed here.');
    }
    final next = state.where((item) => item.phone != phone).toList();
    final saved = await ref
        .read(sharedPreferencesProvider)
        .setString(
          demoAccountsStorageKey,
          jsonEncode(next.map((item) => item.toJson()).toList()),
        );
    if (!saved) {
      throw StateError('Could not remove the local Warden account.');
    }
    state = next;
  }

  Future<void> renameWarden(String phone, String name) async {
    final index = state.indexWhere(
      (item) => item.phone == phone && item.role == UserRole.warden,
    );
    if (index < 0) {
      return;
    }
    final account = state[index];
    final next = [...state];
    next[index] = DemoAccount(
      phone: account.phone,
      name: name,
      role: account.role,
      email: account.email,
      passwordSalt: account.passwordSalt,
      passwordHash: account.passwordHash,
      wardenInvitationId: account.wardenInvitationId,
      isSeeded: account.isSeeded,
    );
    final saved = await ref
        .read(sharedPreferencesProvider)
        .setString(
          demoAccountsStorageKey,
          jsonEncode(next.map((item) => item.toJson()).toList()),
        );
    if (!saved) {
      throw StateError('Could not update the local Warden account.');
    }
    state = next;
  }
}

Future<void> clearPersistedDemoSession(SharedPreferences prefs) async {
  await prefs.remove(SessionKeys.phone);
  await prefs.remove(SessionKeys.name);
  await prefs.remove(SessionKeys.role);
  await prefs.remove(SessionKeys.wardenInvitationId);
}

class AuthNotifier extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final phone = prefs.getString(SessionKeys.phone);
    final name = prefs.getString(SessionKeys.name);
    final roleName = prefs.getString(SessionKeys.role);
    final invitationId = prefs.getString(SessionKeys.wardenInvitationId);
    if (phone == null || name == null || roleName == null) {
      return null;
    }
    for (final role in UserRole.values) {
      if (role.name == roleName) {
        if (role == UserRole.warden &&
            !ref
                .read(staffProvider)
                .any(
                  (member) =>
                      member.phone == phone &&
                      member.active &&
                      member.registered &&
                      (invitationId == null || member.id == invitationId),
                )) {
          return null;
        }
        return AppUser(
          name: name,
          phone: phone,
          role: role,
          wardenInvitationId: invitationId,
        );
      }
    }
    return null;
  }

  Future<void> login(AppUser user) async {
    if (user.role == UserRole.warden &&
        !ref
            .read(staffProvider)
            .any(
              (member) =>
                  member.phone == user.phone &&
                  member.active &&
                  member.registered &&
                  (user.wardenInvitationId == null ||
                      member.id == user.wardenInvitationId),
            )) {
      throw StateError('This Warden account is inactive or unassigned.');
    }
    final prefs = ref.read(sharedPreferencesProvider);
    final phoneSaved = await prefs.setString(SessionKeys.phone, user.phone);
    final nameSaved = await prefs.setString(SessionKeys.name, user.name);
    final roleSaved = await prefs.setString(SessionKeys.role, user.role.name);
    final invitationSaved = user.wardenInvitationId == null
        ? await prefs.remove(SessionKeys.wardenInvitationId)
        : await prefs.setString(
            SessionKeys.wardenInvitationId,
            user.wardenInvitationId!,
          );
    if (!phoneSaved || !nameSaved || !roleSaved || !invitationSaved) {
      throw StateError('Could not save the local demo session.');
    }
    state = user;
  }

  Future<bool> loginWithCredentials({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    for (final account in ref.read(demoAccountsProvider)) {
      if (account.email?.toLowerCase() == normalizedEmail &&
          await account.verifyPassword(password)) {
        if (account.role == UserRole.warden &&
            !ref
                .read(staffProvider)
                .any(
                  (member) =>
                      member.phone == account.phone &&
                      member.active &&
                      member.registered &&
                      (account.wardenInvitationId == null ||
                          member.id == account.wardenInvitationId),
                )) {
          return false;
        }
        await login(account.toAppUser());
        return true;
      }
    }
    return false;
  }

  Future<void> registerInvitedWarden(DemoAccountDraft draft) async {
    if (!draft.wardenRegistration) {
      throw StateError('Warden registration must use an owner invitation.');
    }
    final email = draft.email.trim().toLowerCase();
    final invitation = ref
        .read(staffProvider)
        .where(
          (member) =>
              member.email?.trim().toLowerCase() == email &&
              member.phone == draft.phone &&
              member.active &&
              !member.registered,
        )
        .firstOrNull;
    if (invitation == null) {
      throw StateError('No Warden invitation found. Contact your PG owner.');
    }

    final account = draft.toAccount(
      UserRole.warden,
      wardenInvitationId: invitation.id,
    );
    await ref.read(demoAccountsProvider.notifier).add(account);
    final registered = ref
        .read(staffProvider.notifier)
        .registerInvitation(invitation.id, draft.name);
    if (!registered) {
      await ref.read(demoAccountsProvider.notifier).removeWarden(draft.phone);
      throw StateError('No Warden invitation found. Contact your PG owner.');
    }
    await login(account.toAppUser());
  }

  Future<void> logout() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await clearPersistedDemoSession(prefs);
    state = null;
  }
}
