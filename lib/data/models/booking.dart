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

  Map<String, Object?> toJson() => {
    'id': id,
    'pgId': pgId,
    'pgName': pgName,
    'guestName': guestName,
    'phone': phone,
    'sharing': sharing.name,
    'ac': ac,
    'status': status.name,
    'moveIn': moveIn.toIso8601String(),
    'checkOut': checkOut?.toIso8601String(),
    'bedCode': bedCode,
    'rent': rent,
    'deposit': deposit,
    'platformFee': platformFee,
    'upiApp': upiApp,
  };

  factory Booking.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return Booking(
      id: json['id'] as String,
      pgId: json['pgId'] as String,
      pgName: json['pgName'] as String,
      guestName: json['guestName'] as String,
      phone: json['phone'] as String,
      sharing: SharingType.values.byName(json['sharing'] as String),
      ac: json['ac'] as bool,
      status: BookingStatus.values.byName(json['status'] as String),
      moveIn: DateTime.parse(json['moveIn'] as String),
      checkOut: json['checkOut'] == null
          ? null
          : DateTime.parse(json['checkOut'] as String),
      bedCode: json['bedCode'] as String?,
      rent: json['rent'] as int,
      deposit: json['deposit'] as int,
      platformFee: json['platformFee'] as int,
      upiApp: json['upiApp'] as String?,
    );
  }

  int get total => rent + deposit + platformFee;
}
