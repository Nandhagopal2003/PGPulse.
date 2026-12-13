class WardenAssignment {
  const WardenAssignment({
    required this.id,
    required this.ownerId,
    required this.wardenInvitationId,
    required this.pgId,
    required this.phone,
    required this.name,
    required this.active,
  });

  final String id;
  final String ownerId;
  final String wardenInvitationId;
  final String pgId;
  final String phone;
  final String name;
  final bool active;

  Map<String, Object?> toJson() => {
    'id': id,
    'ownerId': ownerId,
    'wardenInvitationId': wardenInvitationId,
    'pgId': pgId,
    'phone': phone,
    'name': name,
    'active': active,
  };

  factory WardenAssignment.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return WardenAssignment(
      id: json['id'] as String,
      ownerId: json['ownerId'] as String,
      wardenInvitationId: json['wardenInvitationId'] as String,
      pgId: json['pgId'] as String,
      phone: json['phone'] as String,
      name: json['name'] as String,
      active: json['active'] as bool,
    );
  }

  WardenAssignment copyWith({bool? active, String? name}) {
    return WardenAssignment(
      id: id,
      ownerId: ownerId,
      wardenInvitationId: wardenInvitationId,
      pgId: pgId,
      phone: phone,
      name: name ?? this.name,
      active: active ?? this.active,
    );
  }
}
