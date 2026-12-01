import 'package:pgpulse/data/models/enums.dart';

class Booking {
  const Booking({
    required this.id,
    required this.pgId,
    required this.pgName,
    required this.guestName,
    required this.phone,
    required this.sharing,
    required this.ac,
    required this.status,
    required this.moveIn,
    required this.rent,
    this.checkOut,
    this.bedCode,
    this.deposit = 0,
    this.platformFee = 0,
    this.upiApp,
  });

  final String id;
  final String pgId;
  final String pgName;
  final String guestName;
  final String phone;
  final SharingType sharing;
  final bool ac;
  final BookingStatus status;
  final DateTime moveIn;
  final DateTime? checkOut;
  final String? bedCode;
  final int rent;
  final int deposit;
  final int platformFee;
  final String? upiApp;

  int get total => rent + deposit + platformFee;
}
