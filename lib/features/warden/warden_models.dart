class GateEvent {
  const GateEvent({
    required this.id,
    required this.personName,
    required this.roomNumber,
    required this.at,
    required this.arriving,
  });

  final String id;
  final String personName;
  final String roomNumber;
  final DateTime at;
  final bool arriving;
}

class VisitorVisit {
  const VisitorVisit({
    required this.id,
    required this.name,
    required this.roomNumber,
    required this.timeIn,
    this.timeOut,
  });

  final String id;
  final String name;
  final String roomNumber;
  final DateTime timeIn;
  final DateTime? timeOut;

  VisitorVisit copyWith({DateTime? timeOut}) {
    return VisitorVisit(
      id: id,
      name: name,
      roomNumber: roomNumber,
      timeIn: timeIn,
      timeOut: timeOut ?? this.timeOut,
    );
  }
}

class EbReading {
  const EbReading({
    required this.id,
    required this.roomNumber,
    required this.units,
    required this.savedAt,
  });

  final String id;
  final String roomNumber;
  final int units;
  final DateTime savedAt;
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
