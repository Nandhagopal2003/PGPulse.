import 'package:pgpulse/data/models/enums.dart';

class Complaint {
  static const unassignedWardenId = 'unassigned';

  const Complaint({
    required this.id,
    required this.pgId,
    required this.tenantId,
    required this.tenantName,
    required this.roomId,
    required this.roomNumber,
    required this.assignedWardenId,
    required this.category,
    required this.title,
    required this.detail,
    required this.status,
    required this.createdAt,
    this.response,
    this.respondedAt,
  });

  final String id;
  final String pgId;
  final String tenantId;
  final String tenantName;
  final String roomId;
  final String roomNumber;
  final String assignedWardenId;
  final ComplaintCategory category;
  final String title;
  final String detail;
  final ComplaintStatus status;
  final DateTime createdAt;
  final String? response;
  final DateTime? respondedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'pgId': pgId,
    'tenantId': tenantId,
    'tenantName': tenantName,
    'roomId': roomId,
    'roomNumber': roomNumber,
    'assignedWardenId': assignedWardenId,
    'category': category.name,
    'title': title,
    'detail': detail,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'response': response,
    'respondedAt': respondedAt?.toIso8601String(),
  };

  factory Complaint.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return Complaint(
      id: json['id'] as String,
      pgId: json['pgId'] as String,
      tenantId: json['tenantId'] as String,
      tenantName: json['tenantName'] as String,
      roomId: json['roomId'] as String? ?? json['roomNumber'] as String,
      roomNumber: json['roomNumber'] as String,
      assignedWardenId:
          json['assignedWardenId'] as String? ?? unassignedWardenId,
      category: ComplaintCategory.values.byName(
        json['category'] as String? ?? ComplaintCategory.general.name,
      ),
      title: json['title'] as String,
      detail: json['detail'] as String,
      status: ComplaintStatus.values.byName(json['status'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      response: json['response'] as String?,
      respondedAt: json['respondedAt'] == null
          ? null
          : DateTime.parse(json['respondedAt'] as String),
    );
  }

  Complaint copyWith({
    String? pgId,
    String? tenantId,
    String? tenantName,
    String? roomId,
    String? roomNumber,
    String? assignedWardenId,
    ComplaintCategory? category,
    ComplaintStatus? status,
    String? response,
    bool clearResponse = false,
    DateTime? respondedAt,
  }) {
    return Complaint(
      id: id,
      pgId: pgId ?? this.pgId,
      tenantId: tenantId ?? this.tenantId,
      tenantName: tenantName ?? this.tenantName,
      roomId: roomId ?? this.roomId,
      roomNumber: roomNumber ?? this.roomNumber,
      assignedWardenId: assignedWardenId ?? this.assignedWardenId,
      category: category ?? this.category,
      title: title,
      detail: detail,
      status: status ?? this.status,
      createdAt: createdAt,
      response: clearResponse ? null : response ?? this.response,
      respondedAt: respondedAt ?? this.respondedAt,
    );
  }
}
