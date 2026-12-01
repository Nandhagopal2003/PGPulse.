import 'package:pgpulse/data/models/enums.dart';

class DemoAccount {
  const DemoAccount({
    required this.phone,
    required this.name,
    required this.role,
  });

  final String phone;
  final String name;
  final UserRole role;
}

const demoAccounts = <DemoAccount>[
  DemoAccount(phone: '9000000001', name: 'Ramesh', role: UserRole.owner),
  DemoAccount(phone: '9000000002', name: 'Arun', role: UserRole.tenant),
  DemoAccount(phone: '9000000003', name: 'Kumar', role: UserRole.warden),
  DemoAccount(phone: '9000000004', name: 'Nandha', role: UserRole.admin),
];

List<DemoAccount> demoAccountsFor({required bool includeInternal}) {
  if (includeInternal) {
    return demoAccounts;
  }
  return demoAccounts
      .where((account) => publicSignupRoles.contains(account.role))
      .toList(growable: false);
}

DemoAccount? demoAccountFor(String phone, {bool includeInternal = false}) {
  for (final account in demoAccounts) {
    if (account.phone == phone &&
        (includeInternal || publicSignupRoles.contains(account.role))) {
      return account;
    }
  }
  return null;
}
