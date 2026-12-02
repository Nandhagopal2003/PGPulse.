import 'package:pgpulse/core/constants/app_constants.dart';

class GateEvent {
  const GateEvent({
    required this.id,
    required this.personName,
    required this.roomNumber,
    required this.at,
    required this.arriving,
    this.pgId = AppConstants.ownerPgId,
  });

  final String id;
  final String personName;
  final String roomNumber;
  final DateTime at;
  final bool arriving;
  final String pgId;

  Map<String, Object?> toJson() => {
    'id': id,
    'personName': personName,
    'roomNumber': roomNumber,
    'at': at.toIso8601String(),
    'arriving': arriving,
    'pgId': pgId,
  };

  factory GateEvent.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return GateEvent(
      id: json['id'] as String,
      personName: json['personName'] as String,
      roomNumber: json['roomNumber'] as String,
      at: DateTime.parse(json['at'] as String),
      arriving: json['arriving'] as bool,
      pgId: json['pgId'] as String? ?? AppConstants.ownerPgId,
    );
  }
}

class VisitorVisit {
  const VisitorVisit({
    required this.id,
    required this.name,
    required this.roomNumber,
    required this.timeIn,
    this.timeOut,
    this.pgId = AppConstants.ownerPgId,
  });

  final String id;
  final String name;
  final String roomNumber;
  final DateTime timeIn;
  final DateTime? timeOut;
  final String pgId;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'roomNumber': roomNumber,
    'timeIn': timeIn.toIso8601String(),
    'timeOut': timeOut?.toIso8601String(),
    'pgId': pgId,
  };

  factory VisitorVisit.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return VisitorVisit(
      id: json['id'] as String,
      name: json['name'] as String,
      roomNumber: json['roomNumber'] as String,
      timeIn: DateTime.parse(json['timeIn'] as String),
      timeOut: json['timeOut'] == null
          ? null
          : DateTime.parse(json['timeOut'] as String),
      pgId: json['pgId'] as String? ?? AppConstants.ownerPgId,
    );
  }

  VisitorVisit copyWith({DateTime? timeOut, String? pgId}) {
    return VisitorVisit(
      id: id,
      name: name,
      roomNumber: roomNumber,
      timeIn: timeIn,
      timeOut: timeOut ?? this.timeOut,
      pgId: pgId ?? this.pgId,
    );
  }
}

enum EbReadingStatus { pending, approved, rejected }

class EbReading {
  const EbReading({
    required this.id,
    required this.roomNumber,
    required this.units,
    required this.savedAt,
    this.pgId = AppConstants.ownerPgId,
    this.submittedBy,
    this.status = EbReadingStatus.pending,
    this.reviewedAt,
  });

  final String id;
  final String roomNumber;
  final int units;
  final DateTime savedAt;
  final String pgId;
  final String? submittedBy;
  final EbReadingStatus status;
  final DateTime? reviewedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'roomNumber': roomNumber,
    'units': units,
    'savedAt': savedAt.toIso8601String(),
    'pgId': pgId,
    'submittedBy': submittedBy,
    'status': status.name,
    'reviewedAt': reviewedAt?.toIso8601String(),
  };

  factory EbReading.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return EbReading(
      id: json['id'] as String,
      roomNumber: json['roomNumber'] as String,
      units: json['units'] as int,
      savedAt: DateTime.parse(json['savedAt'] as String),
      pgId: json['pgId'] as String? ?? AppConstants.ownerPgId,
      submittedBy: json['submittedBy'] as String?,
      status: EbReadingStatus.values.firstWhere(
        (status) => status.name == json['status'],
        orElse: () => EbReadingStatus.approved,
      ),
      reviewedAt: json['reviewedAt'] == null
          ? null
          : DateTime.parse(json['reviewedAt'] as String),
    );
  }

  EbReading copyWith({EbReadingStatus? status, DateTime? reviewedAt}) {
    return EbReading(
      id: id,
      roomNumber: roomNumber,
      units: units,
      savedAt: savedAt,
      pgId: pgId,
      submittedBy: submittedBy,
      status: status ?? this.status,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }
}

class RoomTask {
  const RoomTask({
    required this.roomId,
    required this.cleaned,
    required this.needsRepair,
  });

  final String roomId;
  final bool cleaned;
  final bool needsRepair;

  Map<String, Object?> toJson() => {
    'roomId': roomId,
    'cleaned': cleaned,
    'needsRepair': needsRepair,
  };

  factory RoomTask.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return RoomTask(
      roomId: json['roomId'] as String,
      cleaned: json['cleaned'] as bool,
      needsRepair: json['needsRepair'] as bool,
    );
  }

  RoomTask copyWith({bool? cleaned, bool? needsRepair}) {
    return RoomTask(
      roomId: roomId,
      cleaned: cleaned ?? this.cleaned,
      needsRepair: needsRepair ?? this.needsRepair,
    );
  }
}

bool sameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

List<GateEvent> gateEventsOn(
  List<GateEvent> events,
  DateTime day, {
  required bool arriving,
}) {
  return [
    for (final event in events)
      if (event.arriving == arriving && sameDay(event.at, day)) event,
  ];
}
