import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/data/local_data_store.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/staff_member.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/warden/warden_models.dart';

StaffMember? currentWardenAssignment(WidgetRef ref) {
  final user = ref.read(authProvider);
  if (user == null || user.role != UserRole.warden) {
    return null;
  }
  final assignment = ref
      .read(wardenAssignmentsProvider)
      .where(
        (item) =>
            item.phone == user.phone &&
            item.active &&
            (user.wardenInvitationId == null ||
                item.wardenInvitationId == user.wardenInvitationId),
      )
      .firstOrNull;
  if (assignment != null) {
    return StaffMember(
      id: assignment.wardenInvitationId,
      name: assignment.name,
      phone: assignment.phone,
      building: '',
      pgId: assignment.pgId,
      registered: true,
    );
  }
  return ref
      .read(staffProvider)
      .where(
        (member) =>
            (user.wardenInvitationId == null
                ? member.phone == user.phone
                : member.id == user.wardenInvitationId) &&
            member.phone == user.phone &&
            member.active &&
            member.registered,
      )
      .firstOrNull;
}

DateTime _todayAt(int hour, int minute) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, hour, minute);
}

final gateLogProvider = NotifierProvider<GateLogNotifier, List<GateEvent>>(
  GateLogNotifier.new,
);

class GateLogNotifier extends PersistedListNotifier<GateEvent> {
  @override
  String get storageKey => LocalDataKeys.gateLogs;

  @override
  List<GateEvent> get defaultValues => [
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

  @override
  GateEvent decodeValue(Object? value) => GateEvent.fromJson(value);

  @override
  Map<String, Object?> encodeValue(GateEvent value) => value.toJson();

  void add({
    required String personName,
    required String roomNumber,
    required bool arriving,
    required String pgId,
  }) {
    final now = DateTime.now();
    state = [
      GateEvent(
        id: 'gate_${now.microsecondsSinceEpoch}',
        personName: personName,
        roomNumber: roomNumber,
        at: now,
        arriving: arriving,
        pgId: pgId,
      ),
      ...state,
    ];
    persist();
  }
}

final visitorLogProvider =
    NotifierProvider<VisitorLogNotifier, List<VisitorVisit>>(
      VisitorLogNotifier.new,
    );

class VisitorLogNotifier extends PersistedListNotifier<VisitorVisit> {
  @override
  String get storageKey => LocalDataKeys.visitorLogs;

  @override
  List<VisitorVisit> get defaultValues => [
    VisitorVisit(
      id: 'visit_anand',
      name: 'Anand',
      roomNumber: '102',
      timeIn: _todayAt(10, 30),
    ),
  ];

  @override
  VisitorVisit decodeValue(Object? value) => VisitorVisit.fromJson(value);

  @override
  Map<String, Object?> encodeValue(VisitorVisit value) => value.toJson();

  void add({
    required String name,
    required String roomNumber,
    required String pgId,
  }) {
    final now = DateTime.now();
    state = [
      VisitorVisit(
        id: 'visit_${now.microsecondsSinceEpoch}',
        name: name,
        roomNumber: roomNumber,
        timeIn: now,
        pgId: pgId,
      ),
      ...state,
    ];
    persist();
  }

  void markOut(String id) {
    final now = DateTime.now();
    state = [
      for (final visit in state)
        if (visit.id == id) visit.copyWith(timeOut: now) else visit,
    ];
    persist();
  }
}

final ebReadingsProvider =
    NotifierProvider<EbReadingsNotifier, List<EbReading>>(
      EbReadingsNotifier.new,
    );

class EbReadingsNotifier extends PersistedListNotifier<EbReading> {
  @override
  String get storageKey => LocalDataKeys.ebReadings;

  @override
  List<EbReading> get defaultValues => [
    EbReading(
      id: 'eb_101',
      roomNumber: '101',
      units: 230,
      savedAt: _todayAt(8, 15),
    ),
  ];

  @override
  EbReading decodeValue(Object? value) => EbReading.fromJson(value);

  @override
  Map<String, Object?> encodeValue(EbReading value) => value.toJson();

  void save({
    required String roomNumber,
    required int units,
    required String pgId,
    required String submittedBy,
  }) {
    final now = DateTime.now();
    state = [
      EbReading(
        id: 'eb_${now.microsecondsSinceEpoch}',
        roomNumber: roomNumber,
        units: units,
        savedAt: now,
        pgId: pgId,
        submittedBy: submittedBy,
      ),
      ...state,
    ];
    persist();
  }

  bool review(String id, EbReadingStatus status) {
    final index = state.indexWhere((reading) => reading.id == id);
    if (index < 0 || state[index].status != EbReadingStatus.pending) {
      return false;
    }
    state = [
      for (final reading in state)
        if (reading.id == id)
          reading.copyWith(status: status, reviewedAt: DateTime.now())
        else
          reading,
    ];
    persist();
    return true;
  }
}

final roomTasksProvider = NotifierProvider<RoomTasksNotifier, List<RoomTask>>(
  RoomTasksNotifier.new,
);

class RoomTasksNotifier extends PersistedListNotifier<RoomTask> {
  @override
  String get storageKey => LocalDataKeys.roomTasks;

  @override
  List<RoomTask> get defaultValues => [
    for (final room in MockData.rooms)
      RoomTask(
        roomId: room.id,
        cleaned: room.id != '101',
        needsRepair: room.id == '101',
      ),
  ];

  @override
  RoomTask decodeValue(Object? value) => RoomTask.fromJson(value);

  @override
  Map<String, Object?> encodeValue(RoomTask value) => value.toJson();

  void setCleaned(String roomId, bool cleaned) {
    final existing = state.where((task) => task.roomId == roomId).firstOrNull;
    state = existing == null
        ? [
            RoomTask(roomId: roomId, cleaned: cleaned, needsRepair: false),
            ...state,
          ]
        : [
            for (final task in state)
              if (task.roomId == roomId)
                task.copyWith(cleaned: cleaned)
              else
                task,
          ];
    persist();
  }

  void setRepair(String roomId, bool needsRepair) {
    final existing = state.where((task) => task.roomId == roomId).firstOrNull;
    state = existing == null
        ? [
            RoomTask(roomId: roomId, cleaned: false, needsRepair: needsRepair),
            ...state,
          ]
        : [
            for (final task in state)
              if (task.roomId == roomId)
                task.copyWith(needsRepair: needsRepair)
              else
                task,
          ];
    persist();
  }
}
