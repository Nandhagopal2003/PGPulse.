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

  Map<String, Object?> toJson() => {
    'id': id,
    'roomId': roomId,
    'code': code,
    'status': status.name,
    'tenantId': tenantId,
    'rentDueDate': rentDueDate?.toIso8601String(),
  };

  factory Bed.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return Bed(
      id: json['id'] as String,
      roomId: json['roomId'] as String,
      code: json['code'] as String,
      status: BedStatus.values.byName(json['status'] as String),
      tenantId: json['tenantId'] as String?,
      rentDueDate: json['rentDueDate'] == null
          ? null
          : DateTime.parse(json['rentDueDate'] as String),
    );
  }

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
