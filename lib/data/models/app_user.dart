import 'package:pgpulse/data/models/enums.dart';

class AppUser {
  const AppUser({
    required this.name,
    required this.phone,
    required this.role,
    this.wardenInvitationId,
  });

  final String name;
  final String phone;
  final UserRole role;
  final String? wardenInvitationId;
}
