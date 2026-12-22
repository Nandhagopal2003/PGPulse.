import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';

const demoAccountsStorageKey = 'demo_accounts_v1';

final _passwordAlgorithm = Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: 120000,
  bits: 256,
);

class DemoAccount {
  const DemoAccount({
    required this.phone,
    required this.name,
    required this.role,
    this.email,
    this.passwordSalt,
    this.passwordHash,
    this.wardenInvitationId,
    this.isSeeded = false,
  });

  final String phone;
  final String name;
  final UserRole role;
  final String? email;
  final String? passwordSalt;
  final String? passwordHash;
  final String? wardenInvitationId;
  final bool isSeeded;

  bool get hasPassword => passwordSalt != null && passwordHash != null;

  AppUser toAppUser() => AppUser(
    name: name,
    phone: phone,
    role: role,
    wardenInvitationId: wardenInvitationId,
  );

  Map<String, Object?> toJson() => {
    'phone': phone,
    'name': name,
    'role': role.name,
    'email': email,
    'passwordSalt': passwordSalt,
    'passwordHash': passwordHash,
    'wardenInvitationId': wardenInvitationId,
    'isSeeded': isSeeded,
  };

  static DemoAccount? tryFromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final phone = value['phone'];
    final name = value['name'];
    final roleName = value['role'];
    final role = UserRole.values.where((item) => item.name == roleName);
    if (phone is! String ||
        phone.isEmpty ||
        name is! String ||
        name.isEmpty ||
        role.isEmpty) {
      return null;
    }

    final email = value['email'];
    final salt = value['passwordSalt'];
    final hash = value['passwordHash'];
    final invitationId = value['wardenInvitationId'];
    final seeded = value['isSeeded'];
    if ((email != null && email is! String) ||
        (salt != null && salt is! String) ||
        (hash != null && hash is! String) ||
        (invitationId != null && invitationId is! String) ||
        (salt == null) != (hash == null) ||
        (seeded != null && seeded is! bool)) {
      return null;
    }
    if (salt != null) {
      try {
        if (base64Decode(salt as String).length != 16 ||
            base64Decode(hash as String).length != 32) {
          return null;
        }
      } on FormatException {
        return null;
      }
    }

    return DemoAccount(
      phone: phone,
      name: name,
      role: role.first,
      email: email as String?,
      passwordSalt: salt as String?,
      passwordHash: hash as String?,
      wardenInvitationId: invitationId as String?,
      isSeeded: seeded == true,
    );
  }

  Future<bool> verifyPassword(String password) async {
    if (!hasPassword) return false;
    final salt = base64Decode(passwordSalt!);
    final expected = base64Decode(passwordHash!);
    final derived = await _passwordAlgorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    final actual = await derived.extractBytes();
    if (actual.length != expected.length) return false;
    var difference = 0;
    for (var index = 0; index < actual.length; index++) {
      difference |= actual[index] ^ expected[index];
    }
    return difference == 0;
  }
}

class DemoAccountDraft {
  const DemoAccountDraft({
    required this.name,
    required this.email,
    required this.phone,
    required this.passwordSalt,
    required this.passwordHash,
    this.wardenRegistration = false,
  });

  final String name;
  final String email;
  final String phone;
  final String passwordSalt;
  final String passwordHash;
  final bool wardenRegistration;

  static Future<DemoAccountDraft> create({
    required String name,
    required String email,
    required String phone,
    required String password,
    bool wardenRegistration = false,
  }) async {
    final salt = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    final derived = await _passwordAlgorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    return DemoAccountDraft(
      name: name.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      passwordSalt: base64Encode(salt),
      passwordHash: base64Encode(await derived.extractBytes()),
      wardenRegistration: wardenRegistration,
    );
  }

  DemoAccount toAccount(UserRole role, {String? wardenInvitationId}) =>
      DemoAccount(
        phone: phone,
        name: name,
        role: role,
        email: email,
        passwordSalt: passwordSalt,
        passwordHash: passwordHash,
        wardenInvitationId: wardenInvitationId,
      );
}

const demoAccounts = <DemoAccount>[
  DemoAccount(
    phone: '9000000001',
    name: 'Ramesh',
    role: UserRole.owner,
    isSeeded: true,
  ),
  DemoAccount(
    phone: '9000000002',
    name: 'Arun',
    role: UserRole.tenant,
    isSeeded: true,
  ),
  DemoAccount(
    phone: '9000000003',
    name: 'Kumar',
    role: UserRole.warden,
    wardenInvitationId: 'staff_kumar',
    isSeeded: true,
  ),
  DemoAccount(
    phone: '9000000004',
    name: 'Nandha',
    role: UserRole.admin,
    isSeeded: true,
  ),
];

List<DemoAccount> decodeDemoAccounts(String? encoded) {
  if (encoded == null) return demoAccounts;
  final decoded = jsonDecode(encoded);
  if (decoded is! List) {
    throw const FormatException('Stored demo accounts must be a list.');
  }
  final accounts = <DemoAccount>[];
  for (final item in decoded) {
    final account = DemoAccount.tryFromJson(item);
    if (account == null) {
      throw const FormatException('A stored demo account is invalid.');
    }
    accounts.add(account);
  }
  return accounts;
}

List<DemoAccount> demoAccountsFor({
  required bool includeInternal,
  Iterable<DemoAccount> accounts = demoAccounts,
}) {
  return [
    for (final account in accounts)
      if (includeInternal || publicSignupRoles.contains(account.role)) account,
  ];
}

DemoAccount? demoAccountFor(
  String phone, {
  bool includeInternal = false,
  Iterable<DemoAccount> accounts = demoAccounts,
}) {
  for (final account in accounts) {
    if (account.phone != phone &&
        !(account.phone.startsWith('+') && account.phone.endsWith(phone))) {
      continue;
    }
    if ((account.role == UserRole.admin || account.role == UserRole.warden) &&
        !includeInternal) {
      return null;
    }
    return account;
  }
  return null;
}
