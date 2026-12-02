import 'package:pgpulse/data/models/enums.dart';

class Room {
  const Room({
    required this.id,
    required this.pgId,
    required this.floor,
    required this.number,
    required this.sharing,
    this.ac = false,
  });

  final String id;
  final String pgId;
  final int floor;
  final String number;
  final SharingType sharing;
  final bool ac;

  Map<String, Object?> toJson() => {
    'id': id,
    'pgId': pgId,
    'floor': floor,
    'number': number,
    'sharing': sharing.name,
    'ac': ac,
  };

  factory Room.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return Room(
      id: json['id'] as String,
      pgId: json['pgId'] as String,
      floor: json['floor'] as int,
      number: json['number'] as String,
      sharing: SharingType.values.byName(json['sharing'] as String),
      ac: json['ac'] as bool,
    );
  }

  Room copyWith({int? floor, SharingType? sharing, bool? ac}) {
    return Room(
      id: id,
      pgId: pgId,
      floor: floor ?? this.floor,
      number: number,
      sharing: sharing ?? this.sharing,
      ac: ac ?? this.ac,
    );
  }
}
