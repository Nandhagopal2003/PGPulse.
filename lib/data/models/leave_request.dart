import 'package:pgpulse/data/models/enums.dart';

class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.pgId,
    required this.bookingId,
    required this.tenantName,
    required this.tenantPhone,
    required this.bedId,
    required this.roomNumber,
    required this.requestedMoveOut,
    required this.reason,
    required this.remarks,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.ownerResponse,
  });

  final String id;
  final String pgId;
  final String bookingId;
  final String tenantName;
  final String tenantPhone;
  final String bedId;
  final String roomNumber;
  final DateTime requestedMoveOut;
  final String reason;
  final String remarks;
  final LeaveRequestStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? ownerResponse;

  Map<String, Object?> toJson() => {
    'id': id,
    'pgId': pgId,
    'bookingId': bookingId,
    'tenantName': tenantName,
    'tenantPhone': tenantPhone,
    'bedId': bedId,
    'roomNumber': roomNumber,
    'requestedMoveOut': requestedMoveOut.toIso8601String(),
    'reason': reason,
    'remarks': remarks,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'ownerResponse': ownerResponse,
  };

  factory LeaveRequest.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return LeaveRequest(
      id: json['id'] as String,
      pgId: json['pgId'] as String,
      bookingId: json['bookingId'] as String,
      tenantName: json['tenantName'] as String,
      tenantPhone: json['tenantPhone'] as String,
      bedId: json['bedId'] as String,
      roomNumber: json['roomNumber'] as String,
      requestedMoveOut: DateTime.parse(json['requestedMoveOut'] as String),
      reason: json['reason'] as String,
      remarks: json['remarks'] as String,
      status: LeaveRequestStatus.values.byName(json['status'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      ownerResponse: json['ownerResponse'] as String?,
    );
  }

  LeaveRequest copyWith({
    LeaveRequestStatus? status,
    String? ownerResponse,
    bool clearOwnerResponse = false,
    DateTime? updatedAt,
  }) {
    return LeaveRequest(
      id: id,
      pgId: pgId,
      bookingId: bookingId,
      tenantName: tenantName,
      tenantPhone: tenantPhone,
      bedId: bedId,
      roomNumber: roomNumber,
      requestedMoveOut: requestedMoveOut,
      reason: reason,
      remarks: remarks,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      ownerResponse: clearOwnerResponse
          ? null
          : ownerResponse ?? this.ownerResponse,
    );
  }
}
