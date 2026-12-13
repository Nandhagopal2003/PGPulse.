enum WardenInvitationStatus { pending, accepted, expired }

class WardenInvitation {
  const WardenInvitation({
    required this.id,
    required this.ownerId,
    required this.pgId,
    required this.name,
    required this.phone,
    required this.email,
    required this.createdAt,
    required this.expiresAt,
    required this.status,
  });

  final String id;
  final String ownerId;
  final String pgId;
  final String name;
  final String phone;
  final String email;
  final DateTime createdAt;
  final DateTime expiresAt;
  final WardenInvitationStatus status;

  WardenInvitationStatus get effectiveStatus =>
      status == WardenInvitationStatus.pending &&
          DateTime.now().isAfter(expiresAt)
      ? WardenInvitationStatus.expired
      : status;

  Map<String, Object?> toJson() => {
    'id': id,
    'ownerId': ownerId,
    'pgId': pgId,
    'name': name,
    'phone': phone,
    'email': email,
    'createdAt': createdAt.toIso8601String(),
    'expiresAt': expiresAt.toIso8601String(),
    'status': status.name,
  };

  factory WardenInvitation.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return WardenInvitation(
      id: json['id'] as String,
      ownerId: json['ownerId'] as String,
      pgId: json['pgId'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      email: json['email'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      status: WardenInvitationStatus.values.byName(json['status'] as String),
    );
  }

  WardenInvitation copyWith({WardenInvitationStatus? status}) {
    return WardenInvitation(
      id: id,
      ownerId: ownerId,
      pgId: pgId,
      name: name,
      phone: phone,
      email: email,
      createdAt: createdAt,
      expiresAt: expiresAt,
      status: status ?? this.status,
    );
  }
}
