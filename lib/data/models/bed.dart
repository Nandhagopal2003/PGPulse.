import 'package:pgpulse/data/models/enums.dart';

class Bed {
  const Bed({
    required this.id,
    required this.roomId,
    required this.code,
    required this.status,
    this.tenantId,
    this.rentDueDate,
  });

  final String id;
  final String roomId;
  final String code;
  final BedStatus status;
  final String? tenantId;
  final DateTime? rentDueDate;

  Bed copyWith({
    BedStatus? status,
    String? tenantId,
    bool clearTenant = false,
    DateTime? rentDueDate,
    bool clearDueDate = false,
  }) {
    return Bed(
      id: id,
      roomId: roomId,
      code: code,
      status: status ?? this.status,
      tenantId: clearTenant ? null : (tenantId ?? this.tenantId),
      rentDueDate: clearDueDate ? null : (rentDueDate ?? this.rentDueDate),
    );
  }
}
