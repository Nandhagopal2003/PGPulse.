import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/features/warden/warden_models.dart';

DateTime _todayAt(int hour, int minute) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, hour, minute);
}

final gateLogProvider = NotifierProvider<GateLogNotifier, List<GateEvent>>(
  GateLogNotifier.new,
);

class GateLogNotifier extends Notifier<List<GateEvent>> {
  @override
  List<GateEvent> build() => [
    GateEvent(
      id: 'gate_ravi',
      personName: 'Ravi',
      roomNumber: '104',
      at: _todayAt(9, 0),
      arriving: true,
    ),
    GateEvent(
      id: 'gate_selva',
      personName: 'Selva',
      roomNumber: '204',
      at: _todayAt(11, 0),
      arriving: false,
    ),
  ];

  void add({
    required String personName,
    required String roomNumber,
    required bool arriving,
  }) {
    final now = DateTime.now();
    state = [
      GateEvent(
        id: 'gate_${now.millisecondsSinceEpoch}',
        personName: personName,
        roomNumber: roomNumber,
        at: now,
        arriving: arriving,
      ),
      ...state,
    ];
  }
}

final visitorLogProvider =
    NotifierProvider<VisitorLogNotifier, List<VisitorVisit>>(
      VisitorLogNotifier.new,
    );

class VisitorLogNotifier extends Notifier<List<VisitorVisit>> {
  @override
  List<VisitorVisit> build() => [
    VisitorVisit(
      id: 'visit_anand',
      name: 'Anand',
      roomNumber: '102',
      timeIn: _todayAt(10, 30),
    ),
  ];

  void add({required String name, required String roomNumber}) {
    final now = DateTime.now();
    state = [
      VisitorVisit(
        id: 'visit_${now.millisecondsSinceEpoch}',
        name: name,
        roomNumber: roomNumber,
        timeIn: now,
      ),
      ...state,
    ];
  }

  void markOut(String id) {
    final now = DateTime.now();
    state = [
      for (final visit in state)
        if (visit.id == id) visit.copyWith(timeOut: now) else visit,
    ];
  }
}

final ebReadingsProvider =
    NotifierProvider<EbReadingsNotifier, List<EbReading>>(
      EbReadingsNotifier.new,
    );

class EbReadingsNotifier extends Notifier<List<EbReading>> {
  @override
  List<EbReading> build() => [
    EbReading(
      id: 'eb_101',
      roomNumber: '101',
      units: 230,
      savedAt: _todayAt(8, 15),
    ),
  ];

  void save({required String roomNumber, required int units}) {
    final now = DateTime.now();
    state = [
      EbReading(
        id: 'eb_${now.millisecondsSinceEpoch}',
        roomNumber: roomNumber,
        units: units,
        savedAt: now,
      ),
      ...state,
    ];
  }
}

final roomTasksProvider = NotifierProvider<RoomTasksNotifier, List<RoomTask>>(
  RoomTasksNotifier.new,
);

class RoomTasksNotifier extends Notifier<List<RoomTask>> {
  @override
  List<RoomTask> build() => [
    for (final room in MockData.rooms)
      RoomTask(
        roomId: room.id,
        cleaned: room.id != '101',
        needsRepair: room.id == '101',
      ),
  ];

  void setCleaned(String roomId, bool cleaned) {
    state = [
      for (final task in state)
        if (task.roomId == roomId) task.copyWith(cleaned: cleaned) else task,
    ];
  }

  void setRepair(String roomId, bool needsRepair) {
    state = [
      for (final task in state)
        if (task.roomId == roomId)
          task.copyWith(needsRepair: needsRepair)
        else
          task,
    ];
  }
}
