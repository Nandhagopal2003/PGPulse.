import 'package:pgpulse/core/constants/app_constants.dart';

class StaffMember {
  const StaffMember({
    required this.id,
    required this.name,
    required this.phone,
    required this.building,
    this.email,
    this.pgId = AppConstants.ownerPgId,
    this.active = true,
    this.registered = true,
  });

  final String id;
  final String name;
  final String phone;
  final String building;
  final String? email;
  final String pgId;
  final bool active;
  final bool registered;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'building': building,
    'email': email,
    'pgId': pgId,
    'active': active,
    'registered': registered,
  };

  factory StaffMember.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return StaffMember(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      building: json['building'] as String,
      email: json['email'] as String?,
      pgId: json['pgId'] as String? ?? AppConstants.ownerPgId,
      active: json['active'] as bool? ?? true,
      registered: json['registered'] as bool? ?? true,
    );
  }

  StaffMember copyWith({
    String? name,
    String? phone,
    String? building,
    String? email,
    String? pgId,
    bool? active,
    bool? registered,
  }) {
    return StaffMember(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      building: building ?? this.building,
      email: email ?? this.email,
      pgId: pgId ?? this.pgId,
      active: active ?? this.active,
      registered: registered ?? this.registered,
    );
  }
}
