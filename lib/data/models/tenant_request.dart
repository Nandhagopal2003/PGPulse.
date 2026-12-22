enum TenantRequestStatus { pending, inProgress, resolved }

extension TenantRequestStatusX on TenantRequestStatus {
  String get label => switch (this) {
    TenantRequestStatus.pending => 'Pending',
    TenantRequestStatus.inProgress => 'In progress',
    TenantRequestStatus.resolved => 'Resolved',
  };
}

class TenantRequest {
  const TenantRequest({
    required this.id,
    required this.pgId,
    required this.bookingId,
    required this.tenantId,
    required this.tenantName,
    required this.tenantPhone,
    required this.roomNumber,
    required this.title,
    required this.detail,
    required this.status,
    required this.createdAt,
    this.ownerResponse,
  });

  final String id;
  final String pgId;
  final String bookingId;
  final String tenantId;
  final String tenantName;
  final String tenantPhone;
  final String roomNumber;
  final String title;
  final String detail;
  final TenantRequestStatus status;
  final DateTime createdAt;
  final String? ownerResponse;

  Map<String, Object?> toJson() => {
    'id': id,
    'pgId': pgId,
    'bookingId': bookingId,
    'tenantId': tenantId,
    'tenantName': tenantName,
    'tenantPhone': tenantPhone,
    'roomNumber': roomNumber,
    'title': title,
    'detail': detail,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'ownerResponse': ownerResponse,
  };

  factory TenantRequest.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return TenantRequest(
      id: json['id'] as String,
      pgId: json['pgId'] as String,
      bookingId: json['bookingId'] as String,
      tenantId: json['tenantId'] as String,
      tenantName: json['tenantName'] as String,
      tenantPhone: json['tenantPhone'] as String,
      roomNumber: json['roomNumber'] as String,
      title: json['title'] as String,
      detail: json['detail'] as String,
      status: TenantRequestStatus.values.byName(json['status'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      ownerResponse: json['ownerResponse'] as String?,
    );
  }

  TenantRequest copyWith({
    TenantRequestStatus? status,
    String? ownerResponse,
    bool clearOwnerResponse = false,
  }) {
    return TenantRequest(
      id: id,
      pgId: pgId,
      bookingId: bookingId,
      tenantId: tenantId,
      tenantName: tenantName,
      tenantPhone: tenantPhone,
      roomNumber: roomNumber,
      title: title,
      detail: detail,
      status: status ?? this.status,
      createdAt: createdAt,
      ownerResponse: clearOwnerResponse
          ? null
          : ownerResponse ?? this.ownerResponse,
    );
  }
}
