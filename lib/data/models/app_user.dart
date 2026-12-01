import 'package:pgpulse/data/models/enums.dart';

class AppUser {
  const AppUser({required this.name, required this.phone, required this.role});

  final String name;
  final String phone;
  final UserRole role;
}
