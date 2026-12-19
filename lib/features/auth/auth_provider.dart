import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/data/models/owner_application.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/models/warden_invitation.dart';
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
  static String ownerProfileComplete(String phone) =>
      'owner_profile_complete_v1_$phone';
}

final authProvider = NotifierProvider<AuthNotifier, AppUser?>(AuthNotifier.new);
final currentOwnerPgsProvider = Provider<List<Pg>>((ref) {
  final user = ref.read(authProvider);
  if (user?.role != UserRole.owner) {
    return const [];
  }
  return ref
      .watch(ownerPgsProvider)
      .where((pg) => pg.ownerId == user!.phone)
      .toList();
});
final currentOwnerPgProvider = Provider<Pg>((ref) {
  final pgs = ref.watch(currentOwnerPgsProvider);
  final selectedId = ref.watch(selectedOwnerPgIdProvider);
  final selected =
      pgs.where((pg) => pg.id == selectedId).firstOrNull ?? pgs.firstOrNull;
  final resolved = selected ?? MockData.ownerPg;
  final roomIds = ref
      .watch(roomsProvider)
      .where((room) => room.pgId == resolved.id)
      .map((room) => room.id)
      .toSet();
  final beds = ref
      .watch(ownerBedsProvider)
      .where((bed) => roomIds.contains(bed.roomId))
      .toList();
  return resolved.copyWith(
    bedsAvailable: beds.where((bed) => bed.status == BedStatus.vacant).length,
    totalBeds: beds.length,
  );
});
final ownerApplicationStatusProvider = Provider<OwnerApplicationStatus?>((ref) {
  final user = ref.watch(authProvider);
  if (user?.role != UserRole.owner) {
    return null;
  }
  return ref
      .watch(ownerApplicationsProvider)
      .where((item) => item.ownerId == user!.phone)
      .firstOrNull
      ?.status;
});
final approvedOwnerProfileCompleteProvider = Provider<bool>((ref) {
  final user = ref.watch(authProvider);
  if (user?.role != UserRole.owner) return false;
  final account = ref
      .watch(demoAccountsProvider)
      .where((item) => item.phone == user!.phone)
      .firstOrNull;
  if (account?.isSeeded == true) return true;
  return ref
          .watch(sharedPreferencesProvider)
          .getBool(SessionKeys.ownerProfileComplete(user!.phone)) ??
      false;
});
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

  Future<void> removeAccount(String phone, UserRole role) async {
    final account = state.where((item) => item.phone == phone).firstOrNull;
    if (account == null || account.role != role) {
      return;
    }
    final next = state.where((item) => item.phone != phone).toList();
    final saved = await ref
        .read(sharedPreferencesProvider)
        .setString(
          demoAccountsStorageKey,
          jsonEncode(next.map((item) => item.toJson()).toList()),
        );
    if (!saved) {
      throw StateError('Could not remove the local demo account.');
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
        final trustedAccount = ref
            .read(demoAccountsProvider)
            .where((account) => account.phone == phone && account.role == role)
            .firstOrNull;
        if (trustedAccount == null) {
          if (role == UserRole.tenant) {
            return AppUser(name: name, phone: phone, role: UserRole.tenant);
          }
          if (role == UserRole.owner) {
            final application = ref
                .read(ownerApplicationsProvider)
                .where((item) => item.ownerId == phone)
                .firstOrNull;
            if (application != null &&
                application.status != OwnerApplicationStatus.approved) {
              return AppUser(
                name: application.ownerName,
                phone: phone,
                role: UserRole.owner,
              );
            }
          }
          return null;
        }
        if (role == UserRole.tenant && trustedAccount.role != UserRole.tenant) {
          return null;
        }
        if (role == UserRole.warden &&
            !_wardenAssignmentExists(phone, invitationId)) {
          return null;
        }
        if (role == UserRole.owner) {
          final application = ref
              .read(ownerApplicationsProvider)
              .where((item) => item.ownerId == phone)
              .firstOrNull;
          if (application == null ||
              (application.status == OwnerApplicationStatus.approved &&
                  !_approvedOwnerAccountExists(phone))) {
            return null;
          }
        }
        return AppUser(
          name: trustedAccount.name,
          phone: phone,
          role: role,
          wardenInvitationId: invitationId,
        );
      }
    }
    return null;
  }

  Future<void> login(AppUser user) async {
    final trustedAccount = ref
        .read(demoAccountsProvider)
        .where(
          (account) => account.phone == user.phone && account.role == user.role,
        )
        .firstOrNull;
    if (trustedAccount == null && user.role != UserRole.tenant) {
      throw StateError('This account is not recognised. Sign in again.');
    }
    if (user.role == UserRole.owner &&
        !_approvedOwnerAccountExists(user.phone)) {
      throw StateError('This Owner account is not approved or active.');
    }
    if (user.role == UserRole.warden &&
        !_wardenAssignmentExists(user.phone, user.wardenInvitationId)) {
      throw StateError('This Warden account is inactive or unassigned.');
    }
    await _saveSession(user);
  }

  Future<void> loginApplicationStatus(AppUser user) async {
    if (user.role != UserRole.owner ||
        !ref
            .read(ownerApplicationsProvider)
            .any((item) => item.ownerId == user.phone)) {
      throw StateError('No Owner application found.');
    }
    await _saveSession(user);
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
            !_wardenAssignmentExists(
              account.phone,
              account.wardenInvitationId,
            )) {
          return false;
        }
        if (account.role == UserRole.owner &&
            !_approvedOwnerAccountExists(account.phone)) {
          return false;
        }
        await login(account.toAppUser());
        return true;
      }
    }
    return false;
  }

  Future<void> registerTenant(DemoAccountDraft draft) async {
    final account = draft.toAccount(UserRole.tenant);
    await ref.read(demoAccountsProvider.notifier).add(account);
    await login(account.toAppUser());
  }

  Future<void> activateApprovedOwner(OwnerApplication application) async {
    if (application.status != OwnerApplicationStatus.approved ||
        application.passwordSalt == null ||
        application.passwordHash == null) {
      throw StateError('The Owner application is not ready for activation.');
    }
    final account = DemoAccount(
      phone: application.mobile,
      name: application.ownerName,
      role: UserRole.owner,
      email: application.email,
      passwordSalt: application.passwordSalt,
      passwordHash: application.passwordHash,
    );
    await ref.read(demoAccountsProvider.notifier).add(account);
  }

  Future<void> registerInvitedWarden(
    DemoAccountDraft draft, {
    String? invitationToken,
  }) async {
    if (!draft.wardenRegistration) {
      throw StateError('Warden registration must use an owner invitation.');
    }
    final email = draft.email.trim().toLowerCase();
    WardenInvitation? localInvitation;
    if (invitationToken != null) {
      localInvitation = ref
          .read(wardenInvitationsProvider)
          .where((item) => item.token == invitationToken)
          .firstOrNull;
      if (localInvitation == null) {
        throw StateError('This Warden invitation link is invalid.');
      }
      if (localInvitation.effectiveStatus == WardenInvitationStatus.expired) {
        throw StateError('This Warden invitation has expired.');
      }
      if (localInvitation.effectiveStatus == WardenInvitationStatus.accepted) {
        throw StateError('This Warden invitation has already been used.');
      }
      if (localInvitation.name != draft.name ||
          localInvitation.phone != draft.phone ||
          localInvitation.email != email) {
        throw StateError(
          'The registration details do not match this invitation.',
        );
      }
    }
    final staffInvitation = ref
        .read(staffProvider)
        .where(
          (member) =>
              member.email?.trim().toLowerCase() == email &&
              member.phone == draft.phone &&
              member.active &&
              !member.registered,
        )
        .firstOrNull;
    if (staffInvitation == null) {
      throw StateError('No Warden invitation found. Contact your PG owner.');
    }

    final account = draft.toAccount(
      UserRole.warden,
      wardenInvitationId: staffInvitation.id,
    );
    await ref.read(demoAccountsProvider.notifier).add(account);
    final registered = ref
        .read(staffProvider.notifier)
        .registerInvitation(staffInvitation.id, draft.name);
    if (!registered) {
      await ref.read(demoAccountsProvider.notifier).removeWarden(draft.phone);
      throw StateError('No Warden invitation found. Contact your PG owner.');
    }
    localInvitation ??= ref
        .read(wardenInvitationsProvider)
        .where(
          (item) =>
              item.email == email &&
              item.phone == draft.phone &&
              item.effectiveStatus == WardenInvitationStatus.pending,
        )
        .firstOrNull;
    if (localInvitation == null) {
      await ref.read(demoAccountsProvider.notifier).removeWarden(draft.phone);
      throw StateError('No Warden invitation found. Contact your PG owner.');
    }
    final invitation = localInvitation;
    ref.read(wardenInvitationsProvider.notifier).accept(invitation.id);
    final acceptedInvitation = ref
        .read(wardenInvitationsProvider)
        .where((item) => item.id == invitation.id)
        .firstOrNull;
    if (acceptedInvitation == null ||
        !ref
            .read(wardenAssignmentsProvider.notifier)
            .assign(
              acceptedInvitation,
              wardenInvitationId: staffInvitation.id,
            )) {
      await ref.read(demoAccountsProvider.notifier).removeWarden(draft.phone);
      throw StateError('No Warden invitation found. Contact your PG owner.');
    }
    await login(account.toAppUser());
  }

  Future<void> logout() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await clearPersistedDemoSession(prefs);
    ref.invalidate(currentOwnerPgsProvider);
    ref.invalidate(currentOwnerPgProvider);
    state = null;
  }

  Future<void> _saveSession(AppUser user) async {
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
    ref.invalidate(currentOwnerPgsProvider);
    ref.invalidate(currentOwnerPgProvider);
    state = user;
  }

  bool _approvedOwnerAccountExists(String phone) {
    final application = ref
        .read(ownerApplicationsProvider)
        .where((item) => item.ownerId == phone)
        .firstOrNull;
    return application?.status == OwnerApplicationStatus.approved &&
        ref
            .read(demoAccountsProvider)
            .any(
              (account) =>
                  account.phone == phone && account.role == UserRole.owner,
            );
  }

  bool _wardenAssignmentExists(String phone, String? invitationId) {
    final assignments = ref.read(wardenAssignmentsProvider);
    if (assignments.any(
      (assignment) =>
          assignment.phone == phone &&
          assignment.active &&
          (invitationId == null ||
              assignment.wardenInvitationId == invitationId),
    )) {
      return true;
    }
    return ref
        .read(staffProvider)
        .any(
          (member) =>
              member.phone == phone &&
              member.active &&
              member.registered &&
              (invitationId == null || member.id == invitationId),
        );
  }
}
