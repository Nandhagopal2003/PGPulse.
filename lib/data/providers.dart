import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/data/local_data_store.dart';
import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/owner_application.dart';
import 'package:pgpulse/data/models/leave_request.dart';
import 'package:pgpulse/data/models/pay_later_request.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/models/pg_listing.dart';
import 'package:pgpulse/data/models/rent_ledger.dart';
import 'package:pgpulse/data/models/rent_row.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/models/staff_member.dart';
import 'package:pgpulse/data/models/tenant.dart';
import 'package:pgpulse/data/models/tenant_request.dart';
import 'package:pgpulse/data/models/warden_assignment.dart';
import 'package:pgpulse/data/models/warden_invitation.dart';

final ownerBedsProvider = NotifierProvider<OwnerBedsNotifier, List<Bed>>(
  OwnerBedsNotifier.new,
);

class OwnerBedsNotifier extends PersistedListNotifier<Bed> {
  @override
  String get storageKey => LocalDataKeys.beds;

  @override
  List<Bed> get defaultValues => List<Bed>.of(MockData.beds);

  @override
  Bed decodeValue(Object? value) => Bed.fromJson(value);

  @override
  Map<String, Object?> encodeValue(Bed value) => value.toJson();

  void setStatus(String bedId, BedStatus status) {
    if (status == BedStatus.vacant) {
      ref.read(tenantsProvider.notifier).markLeft(bedId);
    }
    state = [
      for (final bed in state)
        if (bed.id == bedId)
          bed.copyWith(
            status: status,
            clearTenant: status == BedStatus.vacant,
            clearDueDate: status != BedStatus.due,
          )
        else
          bed,
    ];
    persist();
  }

  bool assignTenant(Tenant tenant) {
    final bed = state.where((item) => item.id == tenant.bedId).firstOrNull;
    if (bed == null ||
        (bed.status != BedStatus.vacant && bed.tenantId != tenant.id)) {
      return false;
    }
    ref.read(tenantsProvider.notifier).upsert(tenant);
    state = [
      for (final bed in state)
        if (bed.id == tenant.bedId)
          bed.copyWith(
            status: BedStatus.paid,
            tenantId: tenant.id,
            clearDueDate: true,
          )
        else
          bed,
    ];
    persist();
    return true;
  }

  void addBeds(List<Bed> beds) {
    final existingIds = state.map((bed) => bed.id).toSet();
    final additions = [
      for (final bed in beds)
        if (!existingIds.contains(bed.id)) bed,
    ];
    if (additions.isEmpty) {
      return;
    }
    state = [...state, ...additions];
    persist();
  }

  void removeBeds(Set<String> bedIds) {
    state = [
      for (final bed in state)
        if (!bedIds.contains(bed.id)) bed,
    ];
    persist();
  }

  void markVacant(String bedId) => setStatus(bedId, BedStatus.vacant);

  void markDue(String bedId, DateTime dueDate) {
    state = [
      for (final bed in state)
        if (bed.id == bedId)
          bed.copyWith(status: BedStatus.due, rentDueDate: dueDate)
        else
          bed,
    ];
    persist();
  }
}

class TenantsNotifier extends PersistedListNotifier<Tenant> {
  @override
  String get storageKey => LocalDataKeys.tenants;

  @override
  List<Tenant> get defaultValues => List<Tenant>.of(MockData.tenants);

  @override
  Tenant decodeValue(Object? value) => Tenant.fromJson(value);

  @override
  Map<String, Object?> encodeValue(Tenant value) => value.toJson();

  void upsert(Tenant tenant) {
    state = [
      for (final current in state)
        if (current.id != tenant.id &&
            (current.left || current.bedId != tenant.bedId))
          current,
      tenant,
    ];
    persist();
  }

  void markLeft(String bedId) {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    state = [
      for (final tenant in state)
        if (tenant.bedId == bedId && !tenant.left)
          tenant.copyWith(left: true, checkOut: tenant.checkOut ?? day)
        else
          tenant,
    ];
    persist();
  }

  void setCheckOut(String tenantId, DateTime checkOut) {
    final day = DateTime(checkOut.year, checkOut.month, checkOut.day);
    state = [
      for (final tenant in state)
        if (tenant.id == tenantId) tenant.copyWith(checkOut: day) else tenant,
    ];
    persist();
  }

  void clearCheckout(String bedId) {
    state = [
      for (final tenant in state)
        if (tenant.bedId == bedId && !tenant.left)
          tenant.copyWith(clearCheckOut: true)
        else
          tenant,
    ];
    persist();
  }

  void addEbShare(String tenantId, int amount) {
    if (amount <= 0) {
      return;
    }
    state = [
      for (final tenant in state)
        if (tenant.id == tenantId)
          tenant.copyWith(ebShare: tenant.ebShare + amount)
        else
          tenant,
    ];
    persist();
  }
}

final ownerPgsProvider = NotifierProvider<OwnerPgsNotifier, List<Pg>>(
  OwnerPgsNotifier.new,
);

class OwnerPgsNotifier extends PersistedListNotifier<Pg> {
  @override
  String get storageKey => LocalDataKeys.ownerPgs;

  @override
  List<Pg> get defaultValues => [MockData.ownerPg];

  @override
  Pg decodeValue(Object? value) => Pg.fromJson(value);

  @override
  Map<String, Object?> encodeValue(Pg value) => value.toJson();

  bool add(Pg pg) {
    if (state.any(
      (item) =>
          item.id == pg.id ||
          (item.name.trim().toLowerCase() == pg.name.trim().toLowerCase() &&
              item.area.trim().toLowerCase() == pg.area.trim().toLowerCase()),
    )) {
      return false;
    }

    state = [...state, pg];
    persist();
    ref
        .read(pgListingsProvider.notifier)
        .upsertOwned(pg, status: PgListingStatus.pending);
    ref.read(selectedOwnerPgIdProvider.notifier).select(pg.id);
    return true;
  }

  bool update(Pg pg) {
    if (!state.any((item) => item.id == pg.id) ||
        pg.floors < 1 ||
        ref
            .read(roomsProvider)
            .any((room) => room.pgId == pg.id && room.floor > pg.floors) ||
        state.any(
          (item) =>
              item.id != pg.id &&
              item.name.trim().toLowerCase() == pg.name.trim().toLowerCase() &&
              item.area.trim().toLowerCase() == pg.area.trim().toLowerCase(),
        )) {
      return false;
    }
    state = [
      for (final item in state)
        if (item.id == pg.id) pg else item,
    ];
    persist();
    ref.read(pgListingsProvider.notifier).upsertOwned(pg);
    return true;
  }

  bool remove(String id) {
    if (state.length <= 1 || !state.any((pg) => pg.id == id)) {
      return false;
    }
    final rooms = ref.read(roomsProvider).where((room) => room.pgId == id);
    final roomIds = rooms.map((room) => room.id).toSet();
    final beds = ref.read(ownerBedsProvider);
    if (beds.any(
      (bed) => roomIds.contains(bed.roomId) && bed.status != BedStatus.vacant,
    )) {
      return false;
    }
    for (final roomId in roomIds) {
      ref.read(roomsProvider.notifier).removeRoom(roomId);
    }
    final next = state.where((pg) => pg.id != id).toList();
    if (ref.read(selectedOwnerPgIdProvider) == id) {
      ref.read(selectedOwnerPgIdProvider.notifier).select(next.first.id);
    }
    state = next;
    persist();
    ref.read(pgListingsProvider.notifier).remove(id);
    return true;
  }
}

final ownerApplicationsProvider =
    NotifierProvider<OwnerApplicationsNotifier, List<OwnerApplication>>(
      OwnerApplicationsNotifier.new,
    );

class OwnerApplicationsNotifier
    extends PersistedListNotifier<OwnerApplication> {
  @override
  String get storageKey => LocalDataKeys.ownerApplications;

  @override
  List<OwnerApplication> get defaultValues => [
    OwnerApplication(
      id: 'owner_application_seed',
      ownerId: '9000000001',
      ownerName: 'Ramesh',
      mobile: '9000000001',
      email: 'ramesh@example.com',
      businessName: "Sri Balaji Men's PG",
      address: 'Ambattur, Chennai',
      buildingCount: 1,
      verificationDetails: 'Seeded demo owner account',
      photoPaths: const [],
      documentPaths: const [],
      status: OwnerApplicationStatus.approved,
      submittedAt: DateTime(2026, 1, 1),
      reviewedAt: DateTime(2026, 1, 2),
      history: [
        OwnerApplicationHistory(
          status: OwnerApplicationStatus.pending,
          at: DateTime(2026, 1, 1),
        ),
        OwnerApplicationHistory(
          status: OwnerApplicationStatus.approved,
          at: DateTime(2026, 1, 2),
        ),
      ],
    ),
    OwnerApplication(
      id: 'owner_application_demo_pending',
      ownerId: '9000000011',
      ownerName: 'Meenakshi',
      mobile: '9000000011',
      email: 'meenakshi@example.com',
      businessName: 'Malar Residency',
      address: 'Porur, Chennai',
      buildingCount: 1,
      verificationDetails: 'Demo property ownership and business details',
      photoPaths: const [],
      documentPaths: const [],
      status: OwnerApplicationStatus.pending,
      submittedAt: DateTime(2026, 12, 1),
      history: [
        OwnerApplicationHistory(
          status: OwnerApplicationStatus.pending,
          at: DateTime(2026, 12, 1),
        ),
      ],
    ),
    OwnerApplication(
      id: 'owner_application_demo_rejected',
      ownerId: '9000000012',
      ownerName: 'Kavitha',
      mobile: '9000000012',
      email: 'kavitha@example.com',
      businessName: 'Green Valley PG',
      address: 'Tambaram, Chennai',
      buildingCount: 2,
      verificationDetails: 'Submitted verification details',
      photoPaths: const [],
      documentPaths: const [],
      status: OwnerApplicationStatus.rejected,
      submittedAt: DateTime(2026, 11, 20),
      reviewedAt: DateTime(2026, 11, 21),
      reviewNote: 'Please upload a clearer property ownership document.',
      history: [
        OwnerApplicationHistory(
          status: OwnerApplicationStatus.pending,
          at: DateTime(2026, 11, 20),
        ),
        OwnerApplicationHistory(
          status: OwnerApplicationStatus.rejected,
          at: DateTime(2026, 11, 21),
          note: 'Please upload a clearer property ownership document.',
        ),
      ],
    ),
  ];

  @override
  OwnerApplication decodeValue(Object? value) =>
      OwnerApplication.fromJson(value);

  @override
  Map<String, Object?> encodeValue(OwnerApplication value) => value.toJson();

  bool submit(OwnerApplication application) {
    if (state.any((item) => item.ownerId == application.ownerId)) {
      return false;
    }
    state = [...state, application];
    persist();
    return true;
  }

  bool review(String id, OwnerApplicationStatus status, {String? note}) {
    if (status == OwnerApplicationStatus.pending) {
      return false;
    }
    final index = state.indexWhere((item) => item.id == id);
    if (index < 0) {
      return false;
    }
    final now = DateTime.now();
    final current = state[index];
    final next = current.copyWith(
      status: status,
      reviewedAt: now,
      reviewNote: note,
      clearReviewNote: note == null,
      history: [
        ...current.history,
        OwnerApplicationHistory(status: status, at: now, note: note),
      ],
    );
    state = [
      for (final item in state)
        if (item.id == id) next else item,
    ];
    persist();
    if (status == OwnerApplicationStatus.approved &&
        !ref
            .read(ownerPgsProvider)
            .any((pg) => pg.ownerId == current.ownerId)) {
      ref
          .read(ownerPgsProvider.notifier)
          .add(
            Pg(
              id: 'pg_owner_${current.ownerId}',
              name: current.businessName,
              area: current.address.split(',').first.trim(),
              address: current.address,
              ownerName: current.ownerName,
              ownerId: current.ownerId,
              ownerPhone: current.mobile,
              floors: 1,
              totalBeds: 0,
              bedsAvailable: 0,
              priceFrom: 0,
              sharing: const [],
              ac: false,
              food: false,
              gender: PgGender.men,
              distanceLabel: '',
              rating: 0,
              reviewCount: 0,
              amenities: const [],
            ),
          );
    }
    return true;
  }
}

final wardenInvitationsProvider =
    NotifierProvider<WardenInvitationsNotifier, List<WardenInvitation>>(
      WardenInvitationsNotifier.new,
    );

class WardenInvitationsNotifier
    extends PersistedListNotifier<WardenInvitation> {
  @override
  String get storageKey => LocalDataKeys.wardenInvitations;

  @override
  List<WardenInvitation> get defaultValues => const [];

  @override
  WardenInvitation decodeValue(Object? value) =>
      WardenInvitation.fromJson(value);

  @override
  Map<String, Object?> encodeValue(WardenInvitation value) => value.toJson();

  WardenInvitation? invite({
    required String ownerId,
    required String pgId,
    required String name,
    required String phone,
    required String email,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    if (name.trim().length < 2 ||
        !RegExp(r'^[6-9]\d{9}$').hasMatch(phone) ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail) ||
        !ref
            .read(ownerPgsProvider)
            .any((pg) => pg.id == pgId && pg.ownerId == ownerId) ||
        state.any(
          (item) =>
              item.status == WardenInvitationStatus.pending &&
              (item.email == normalizedEmail || item.phone == phone),
        )) {
      return null;
    }
    final now = DateTime.now();
    final random = Random.secure();
    String token;
    do {
      token = base64Url
          .encode(List<int>.generate(32, (_) => random.nextInt(256)))
          .replaceAll('=', '');
    } while (state.any((item) => item.token == token));
    final invitation = WardenInvitation(
      id: 'warden_invitation_${now.microsecondsSinceEpoch}',
      token: token,
      ownerId: ownerId,
      pgId: pgId,
      name: name.trim(),
      phone: phone,
      email: normalizedEmail,
      createdAt: now,
      expiresAt: now.add(const Duration(days: 7)),
      status: WardenInvitationStatus.pending,
    );
    state = [...state, invitation];
    persist();
    return invitation;
  }

  void accept(String id) {
    state = [
      for (final item in state)
        if (item.id == id &&
            item.effectiveStatus == WardenInvitationStatus.pending)
          item.copyWith(status: WardenInvitationStatus.accepted)
        else
          item,
    ];
    persist();
  }
}

final wardenAssignmentsProvider =
    NotifierProvider<WardenAssignmentsNotifier, List<WardenAssignment>>(
      WardenAssignmentsNotifier.new,
    );

class WardenAssignmentsNotifier
    extends PersistedListNotifier<WardenAssignment> {
  @override
  String get storageKey => LocalDataKeys.wardenAssignments;

  @override
  List<WardenAssignment> get defaultValues => const [
    WardenAssignment(
      id: 'warden_assignment_seed',
      ownerId: '9000000001',
      wardenInvitationId: 'staff_kumar',
      pgId: AppConstants.ownerPgId,
      phone: '9000000003',
      name: 'Kumar',
      active: true,
    ),
  ];

  @override
  WardenAssignment decodeValue(Object? value) =>
      WardenAssignment.fromJson(value);

  @override
  Map<String, Object?> encodeValue(WardenAssignment value) => value.toJson();

  bool assign(WardenInvitation invitation, {String? wardenInvitationId}) {
    if (invitation.status != WardenInvitationStatus.accepted ||
        state.any(
          (item) =>
              item.wardenInvitationId == (wardenInvitationId ?? invitation.id),
        )) {
      return false;
    }
    state = [
      ...state,
      WardenAssignment(
        id: 'warden_assignment_${invitation.id}',
        ownerId: invitation.ownerId,
        wardenInvitationId: wardenInvitationId ?? invitation.id,
        pgId: invitation.pgId,
        phone: invitation.phone,
        name: invitation.name,
        active: true,
      ),
    ];
    persist();
    return true;
  }
}

final selectedOwnerPgIdProvider =
    NotifierProvider<SelectedOwnerPgIdNotifier, String>(
      SelectedOwnerPgIdNotifier.new,
    );

class SelectedOwnerPgIdNotifier extends Notifier<String> {
  @override
  String build() => ref
      .read(localDataStoreProvider)
      .readObject(
        key: LocalDataKeys.selectedOwnerPg,
        decode: (value) => value as String,
        defaults: MockData.ownerPg.id,
      );

  void select(String id) {
    if (!ref.read(ownerPgsProvider).any((pg) => pg.id == id)) {
      return;
    }
    state = id;
    ref
        .read(localDataStoreProvider)
        .writeJson(LocalDataKeys.selectedOwnerPg, id);
  }
}

final ownerPgProvider = Provider<Pg>((ref) {
  final pgs = ref.watch(ownerPgsProvider);
  final selectedId = ref.watch(selectedOwnerPgIdProvider);
  final selected =
      pgs.where((pg) => pg.id == selectedId).firstOrNull ??
      pgs.firstOrNull ??
      MockData.ownerPg;
  final roomIds = ref
      .watch(roomsProvider)
      .where((room) => room.pgId == selected.id)
      .map((room) => room.id)
      .toSet();
  final beds = ref
      .watch(ownerBedsProvider)
      .where((bed) => roomIds.contains(bed.roomId))
      .toList();
  return selected.copyWith(
    bedsAvailable: beds.where((bed) => bed.status == BedStatus.vacant).length,
    totalBeds: beds.length,
  );
});

final pgListingsProvider =
    NotifierProvider<PgListingsNotifier, List<PgListing>>(
      PgListingsNotifier.new,
    );

class PgListingsNotifier extends PersistedListNotifier<PgListing> {
  @override
  String get storageKey => LocalDataKeys.listings;

  @override
  List<PgListing> get defaultValues => [
    for (final pg in MockData.listings)
      PgListing(
        pg: pg,
        status: PgListingStatus.live,
        hasTnebBill: true,
        ownerIdVerified: true,
      ),
    PgListing(
      pg: MockData.pendingPg,
      status: PgListingStatus.pending,
      hasTnebBill: true,
      ownerIdVerified: false,
    ),
  ];

  @override
  PgListing decodeValue(Object? value) => PgListing.fromJson(value);

  @override
  Map<String, Object?> encodeValue(PgListing value) => value.toJson();

  void upsertOwned(Pg pg, {PgListingStatus? status}) {
    final current = state.where((item) => item.pg.id == pg.id).firstOrNull;
    if (current == null) {
      state = [
        ...state,
        PgListing(
          pg: pg,
          status: status ?? PgListingStatus.pending,
          hasTnebBill: false,
          ownerIdVerified: false,
        ),
      ];
    } else {
      state = [
        for (final item in state)
          if (item.pg.id == pg.id)
            item.copyWith(pg: pg, status: status)
          else
            item,
      ];
    }
    persist();
  }

  void remove(String id) {
    state = [
      for (final listing in state)
        if (listing.pg.id != id) listing,
    ];
    persist();
  }

  bool approve(String id) => _review(id, PgListingStatus.live);

  bool reject(String id, String reason) {
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      return false;
    }
    return _review(
      id,
      PgListingStatus.rejected,
      rejectionReason: trimmedReason,
    );
  }

  bool _review(String id, PgListingStatus status, {String? rejectionReason}) {
    final listing = state.where((item) => item.pg.id == id).firstOrNull;
    if (listing == null || listing.status != PgListingStatus.pending) {
      return false;
    }
    state = [
      for (final item in state)
        if (item.pg.id == id)
          item.copyWith(
            status: status,
            rejectionReason: rejectionReason,
            clearRejectionReason: rejectionReason == null,
          )
        else
          item,
    ];
    persist();
    return true;
  }
}

final listingsProvider = Provider<List<Pg>>((ref) {
  final ownedPgs = {for (final pg in ref.watch(ownerPgsProvider)) pg.id: pg};
  final roomsByPg = <String, Set<String>>{};
  for (final room in ref.watch(roomsProvider)) {
    roomsByPg.putIfAbsent(room.pgId, () => {}).add(room.id);
  }
  final beds = ref.watch(ownerBedsProvider);
  return [
    for (final listing in ref.watch(pgListingsProvider))
      if (listing.status == PgListingStatus.live)
        _liveOwnedListing(
          listing.pg,
          ownedPgs[listing.pg.id],
          roomsByPg[listing.pg.id],
          beds,
        ),
  ];
});

Pg _liveOwnedListing(
  Pg listed,
  Pg? owned,
  Set<String>? roomIds,
  List<Bed> beds,
) {
  if (owned == null) {
    return listed;
  }
  final ownedBeds = beds
      .where((bed) => roomIds?.contains(bed.roomId) ?? false)
      .toList();
  return owned.copyWith(
    totalBeds: ownedBeds.length,
    bedsAvailable: ownedBeds
        .where((bed) => bed.status == BedStatus.vacant)
        .length,
  );
}

final roomsProvider = NotifierProvider<RoomsNotifier, List<Room>>(
  RoomsNotifier.new,
);

class RoomsNotifier extends PersistedListNotifier<Room> {
  @override
  String get storageKey => LocalDataKeys.rooms;

  @override
  List<Room> get defaultValues => List<Room>.of(MockData.rooms);

  @override
  Room decodeValue(Object? value) => Room.fromJson(value);

  @override
  Map<String, Object?> encodeValue(Room value) => value.toJson();

  bool addRoom(Room room) {
    final error = validateRoom(room);
    if (error != null) {
      return false;
    }

    state = [...state, room];
    ref.read(ownerBedsProvider.notifier).addBeds(_bedsFor(room));
    persist();
    return true;
  }

  String? validateRoom(Room room) {
    final pg = ref
        .read(ownerPgsProvider)
        .where((item) => item.id == room.pgId)
        .firstOrNull;
    if (room.number.length != 3 || !RegExp(r'^\d{3}$').hasMatch(room.number)) {
      return 'Room number must contain exactly 3 digits.';
    }
    if (pg == null) {
      return 'The selected PG could not be found.';
    }
    if (room.floor < 1 || room.floor > pg.floors) {
      return 'Select an existing floor for this room.';
    }
    if (state.any(
      (existing) =>
          existing.id == room.id ||
          (existing.pgId == room.pgId && existing.number == room.number),
    )) {
      return 'Room ${room.number} already exists.';
    }
    return null;
  }

  bool updateRoom(Room room) {
    final current = state.where((item) => item.id == room.id).firstOrNull;
    final pg = ref
        .read(ownerPgsProvider)
        .where((item) => item.id == room.pgId)
        .firstOrNull;
    if (current == null ||
        pg == null ||
        current.pgId != room.pgId ||
        current.number != room.number ||
        room.floor < 1 ||
        room.floor > pg.floors) {
      return false;
    }

    final currentBeds = ref
        .read(ownerBedsProvider)
        .where((bed) => bed.roomId == room.id)
        .toList();
    final desiredCount = _bedCount(room.sharing);
    if (currentBeds.length > desiredCount &&
        currentBeds
            .where((bed) => bed.code.codeUnitAt(0) >= 65 + desiredCount)
            .any((bed) => bed.status != BedStatus.vacant)) {
      return false;
    }

    final removed = currentBeds
        .where((bed) => bed.code.codeUnitAt(0) >= 65 + desiredCount)
        .map((bed) => bed.id)
        .toSet();
    ref.read(ownerBedsProvider.notifier).removeBeds(removed);
    ref.read(ownerBedsProvider.notifier).addBeds(_bedsFor(room));
    state = [
      for (final item in state)
        if (item.id == room.id) room else item,
    ];
    persist();
    return true;
  }

  bool removeRoom(String roomId) {
    if (!state.any((room) => room.id == roomId)) {
      return false;
    }
    final beds = ref
        .read(ownerBedsProvider)
        .where((bed) => bed.roomId == roomId)
        .toList();
    if (beds.any((bed) => bed.status != BedStatus.vacant)) {
      return false;
    }
    state = [
      for (final room in state)
        if (room.id != roomId) room,
    ];
    ref
        .read(ownerBedsProvider.notifier)
        .removeBeds(beds.map((bed) => bed.id).toSet());
    persist();
    return true;
  }

  List<Bed> _bedsFor(Room room) {
    final existing = ref.read(ownerBedsProvider);
    return [
      for (var index = 0; index < _bedCount(room.sharing); index++)
        if (!existing.any(
          (bed) => bed.id == '${room.id}${String.fromCharCode(65 + index)}',
        ))
          Bed(
            id: '${room.id}${String.fromCharCode(65 + index)}',
            roomId: room.id,
            code: String.fromCharCode(65 + index),
            status: BedStatus.vacant,
          ),
    ];
  }

  int _bedCount(SharingType sharing) => switch (sharing) {
    SharingType.one => 1,
    SharingType.two => 2,
    SharingType.three => 3,
    SharingType.four => 4,
  };
}

final tenantsProvider = NotifierProvider<TenantsNotifier, List<Tenant>>(
  TenantsNotifier.new,
);

final complaintsProvider =
    NotifierProvider<ComplaintsNotifier, List<Complaint>>(
      ComplaintsNotifier.new,
    );

class ComplaintsNotifier extends PersistedListNotifier<Complaint> {
  @override
  List<Complaint> build() {
    final complaints = super.build();
    final staff = ref.read(staffProvider);
    return [
      for (final complaint in complaints)
        complaint.assignedWardenId == Complaint.unassignedWardenId
            ? complaint.copyWith(
                assignedWardenId:
                    staff
                        .where(
                          (member) =>
                              member.pgId == complaint.pgId &&
                              member.active &&
                              member.registered,
                        )
                        .firstOrNull
                        ?.id ??
                    Complaint.unassignedWardenId,
              )
            : complaint,
    ];
  }

  @override
  String get storageKey => LocalDataKeys.complaints;

  @override
  List<Complaint> get defaultValues => List.of(MockData.complaints);

  @override
  Complaint decodeValue(Object? value) => Complaint.fromJson(value);

  @override
  Map<String, Object?> encodeValue(Complaint value) => value.toJson();

  void raise({
    required String pgId,
    required String tenantId,
    required String tenantName,
    required String roomId,
    required String roomNumber,
    required String assignedWardenId,
    required ComplaintCategory category,
    required String title,
    required String detail,
  }) {
    final now = DateTime.now();
    state = [
      Complaint(
        id: 'cmp_${now.microsecondsSinceEpoch}',
        pgId: pgId,
        tenantId: tenantId,
        tenantName: tenantName,
        roomId: roomId,
        roomNumber: roomNumber,
        assignedWardenId: assignedWardenId,
        category: category,
        title: title,
        detail: detail,
        status: ComplaintStatus.open,
        createdAt: DateTime(now.year, now.month, now.day),
      ),
      ...state,
    ];
    persist();
  }

  void setStatus(String id, ComplaintStatus status) {
    state = [
      for (final complaint in state)
        if (complaint.id == id)
          complaint.copyWith(status: status)
        else
          complaint,
    ];
    persist();
  }

  void respond(String id, ComplaintStatus status, String response) {
    final trimmed = response.trim();
    state = [
      for (final complaint in state)
        if (complaint.id == id)
          complaint.copyWith(
            status: status,
            response: trimmed,
            clearResponse: trimmed.isEmpty,
            respondedAt: trimmed.isEmpty ? null : DateTime.now(),
          )
        else
          complaint,
    ];
    persist();
  }
}

enum PgPlan { free, pro }

final planProvider = NotifierProvider<PlanNotifier, PgPlan>(PlanNotifier.new);

class PlanNotifier extends Notifier<PgPlan> {
  @override
  PgPlan build() {
    final stored = ref
        .read(localDataStoreProvider)
        .readObject(
          key: LocalDataKeys.plan,
          decode: (value) => PgPlan.values.byName(value as String),
          defaults: PgPlan.free,
        );
    return stored;
  }

  void upgrade() {
    state = PgPlan.pro;
    ref.read(localDataStoreProvider).writeJson(LocalDataKeys.plan, state.name);
  }

  void setPlan(PgPlan plan) {
    state = plan;
    ref.read(localDataStoreProvider).writeJson(LocalDataKeys.plan, state.name);
  }
}

final staffProvider = NotifierProvider<StaffNotifier, List<StaffMember>>(
  StaffNotifier.new,
);

class StaffNotifier extends PersistedListNotifier<StaffMember> {
  @override
  String get storageKey => LocalDataKeys.staff;

  @override
  List<StaffMember> get defaultValues => const [
    StaffMember(
      id: 'staff_kumar',
      name: 'Kumar',
      phone: '9000000003',
      building: "Sri Balaji Men's PG",
    ),
    StaffMember(
      id: 'staff_senthil',
      name: 'Senthil',
      phone: '9841022330',
      building: "Sri Balaji Men's PG",
    ),
  ];

  @override
  StaffMember decodeValue(Object? value) => StaffMember.fromJson(value);

  @override
  Map<String, Object?> encodeValue(StaffMember value) => value.toJson();

  WardenInvitation? invite({
    required String name,
    required String phone,
    required String email,
    required String pgId,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    if (name.trim().length < 2 ||
        !RegExp(r'^[6-9]\d{9}$').hasMatch(phone) ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail) ||
        !ref.read(ownerPgsProvider).any((pg) => pg.id == pgId) ||
        state.any(
          (member) =>
              member.email?.trim().toLowerCase() == normalizedEmail ||
              member.phone == phone,
        )) {
      return null;
    }

    final baseId = 'warden_invite_${DateTime.now().microsecondsSinceEpoch}';
    var id = baseId;
    for (var suffix = 1; state.any((member) => member.id == id); suffix++) {
      id = '${baseId}_$suffix';
    }
    final pg = ref.read(ownerPgsProvider).firstWhere((item) => item.id == pgId);
    state = [
      ...state,
      StaffMember(
        id: id,
        name: name.trim(),
        phone: phone,
        email: normalizedEmail,
        building: pg.name,
        pgId: pg.id,
        registered: false,
      ),
    ];
    persist();
    final invitation = ref
        .read(wardenInvitationsProvider.notifier)
        .invite(
          ownerId: pg.ownerId,
          pgId: pg.id,
          name: name.trim(),
          phone: phone,
          email: normalizedEmail,
        );
    if (invitation == null) {
      state = state.where((member) => member.id != id).toList();
      persist();
      return null;
    }
    return invitation;
  }

  bool registerInvitation(String id, String name) {
    final index = state.indexWhere(
      (member) => member.id == id && member.active && !member.registered,
    );
    if (index < 0 || name.trim().length < 2) {
      return false;
    }
    state = [
      for (final member in state)
        if (member.id == id)
          member.copyWith(name: name.trim(), registered: true)
        else
          member,
    ];
    persist();
    return true;
  }

  bool add({
    required String name,
    required String phone,
    required String building,
    required String pgId,
    String? email,
  }) {
    if (ref.read(planProvider) == PgPlan.free) {
      return false;
    }
    final id = 'staff_${phone}_$name';
    if (state.any(
      (member) =>
          member.id == id ||
          member.phone == phone ||
          (email != null && member.email?.toLowerCase() == email.toLowerCase()),
    )) {
      return false;
    }
    state = [
      ...state,
      StaffMember(
        id: id,
        name: name,
        phone: phone,
        building: building,
        email: email,
        pgId: pgId,
      ),
    ];
    persist();
    return true;
  }

  bool update(StaffMember member) {
    if (!state.any((item) => item.id == member.id) ||
        state.any(
          (item) =>
              item.id != member.id &&
              (item.phone == member.phone ||
                  (member.email != null &&
                      item.email?.toLowerCase() ==
                          member.email!.toLowerCase())),
        )) {
      return false;
    }
    state = [
      for (final item in state)
        if (item.id == member.id) member else item,
    ];
    persist();
    return true;
  }

  bool remove(String id) {
    if (!state.any((member) => member.id == id)) {
      return false;
    }
    state = [
      for (final member in state)
        if (member.id != id) member,
    ];
    persist();
    return true;
  }
}

final bookingsProvider = NotifierProvider<BookingsNotifier, List<Booking>>(
  BookingsNotifier.new,
);

class BookingsNotifier extends PersistedListNotifier<Booking> {
  @override
  String get storageKey => LocalDataKeys.bookings;

  @override
  List<Booking> get defaultValues => List.of(MockData.bookings);

  @override
  Booking decodeValue(Object? value) => Booking.fromJson(value);

  @override
  Map<String, Object?> encodeValue(Booking value) => value.toJson();

  void request(Booking booking) {
    if (state.any((existing) => existing.id == booking.id)) {
      return;
    }
    state = [booking, ...state];
    persist();
  }
}

final tenantRequestsProvider =
    NotifierProvider<TenantRequestsNotifier, List<TenantRequest>>(
      TenantRequestsNotifier.new,
    );

class TenantRequestsNotifier extends PersistedListNotifier<TenantRequest> {
  @override
  String get storageKey => LocalDataKeys.tenantRequests;

  @override
  List<TenantRequest> get defaultValues => const [];

  @override
  TenantRequest decodeValue(Object? value) => TenantRequest.fromJson(value);

  @override
  Map<String, Object?> encodeValue(TenantRequest value) => value.toJson();

  bool submit(TenantRequest request) {
    if (state.any((item) => item.id == request.id)) {
      return false;
    }
    state = [request, ...state];
    persist();
    return true;
  }

  bool setStatus(
    String id,
    TenantRequestStatus status, {
    String? ownerResponse,
  }) {
    if (!state.any((request) => request.id == id)) {
      return false;
    }
    state = [
      for (final request in state)
        if (request.id == id)
          request.copyWith(
            status: status,
            ownerResponse: ownerResponse,
            clearOwnerResponse: ownerResponse == null,
          )
        else
          request,
    ];
    persist();
    return true;
  }
}

final leaveRequestsProvider =
    NotifierProvider<LeaveRequestsNotifier, List<LeaveRequest>>(
      LeaveRequestsNotifier.new,
    );

class LeaveRequestsNotifier extends PersistedListNotifier<LeaveRequest> {
  @override
  String get storageKey => LocalDataKeys.leaveRequests;

  @override
  List<LeaveRequest> get defaultValues => const [];

  @override
  LeaveRequest decodeValue(Object? value) => LeaveRequest.fromJson(value);

  @override
  Map<String, Object?> encodeValue(LeaveRequest value) => value.toJson();

  bool submit(LeaveRequest request) {
    final alreadyActive = state.any(
      (item) =>
          item.bookingId == request.bookingId &&
          (item.status == LeaveRequestStatus.pending ||
              item.status == LeaveRequestStatus.approved),
    );
    if (alreadyActive) {
      return false;
    }
    state = [request, ...state];
    persist();
    return true;
  }

  bool cancel(String id) {
    final request = state.where((item) => item.id == id).firstOrNull;
    if (request == null || request.status != LeaveRequestStatus.pending) {
      return false;
    }
    _update(
      id,
      status: LeaveRequestStatus.cancelled,
      ownerResponse: null,
      clearOwnerResponse: true,
    );
    return true;
  }

  bool approve(String id, String response) {
    final request = state.where((item) => item.id == id).firstOrNull;
    if (request == null || request.status != LeaveRequestStatus.pending) {
      return false;
    }
    _update(
      id,
      status: LeaveRequestStatus.approved,
      ownerResponse: response.trim(),
    );
    return true;
  }

  bool reject(String id, String response) {
    final request = state.where((item) => item.id == id).firstOrNull;
    if (request == null ||
        request.status != LeaveRequestStatus.pending ||
        response.trim().isEmpty) {
      return false;
    }
    _update(
      id,
      status: LeaveRequestStatus.rejected,
      ownerResponse: response.trim(),
    );
    return true;
  }

  bool complete(String id) {
    final request = state.where((item) => item.id == id).firstOrNull;
    if (request == null || request.status != LeaveRequestStatus.approved) {
      return false;
    }
    ref.read(ownerBedsProvider.notifier).markVacant(request.bedId);
    _update(id, status: LeaveRequestStatus.completed);
    return true;
  }

  void _update(
    String id, {
    required LeaveRequestStatus status,
    String? ownerResponse,
    bool clearOwnerResponse = false,
  }) {
    final now = DateTime.now();
    state = [
      for (final request in state)
        if (request.id == id)
          request.copyWith(
            status: status,
            ownerResponse: ownerResponse,
            clearOwnerResponse: clearOwnerResponse,
            updatedAt: now,
          )
        else
          request,
    ];
    persist();
  }
}

final savedPgsProvider = NotifierProvider<SavedPgsNotifier, Set<String>>(
  SavedPgsNotifier.new,
);

class SavedPgsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref
      .read(localDataStoreProvider)
      .readStringSet(key: LocalDataKeys.savedPgs, defaults: {});

  void toggle(String pgId) {
    if (state.contains(pgId)) {
      state = {
        for (final id in state)
          if (id != pgId) id,
      };
    } else {
      state = {...state, pgId};
    }
    ref
        .read(localDataStoreProvider)
        .writeJson(LocalDataKeys.savedPgs, state.toList()..sort());
  }
}

final rentLedgerProvider = NotifierProvider<RentLedgerNotifier, RentLedger>(
  RentLedgerNotifier.new,
);

class RentLedgerNotifier extends Notifier<RentLedger> {
  static final _liveMonth = DateTime(2026, 11);
  static final _earliest = DateTime(2026, 1);
  static final _latest = DateTime(2027, 12);

  @override
  RentLedger build() => ref
      .read(localDataStoreProvider)
      .readObject(
        key: LocalDataKeys.rentLedger,
        decode: RentLedger.fromJson,
        defaults: RentLedger(month: _liveMonth, marks: {}),
      );

  void shiftMonth(int delta) {
    final next = DateTime(state.month.year, state.month.month + delta);
    if (next.isBefore(_earliest) || next.isAfter(_latest)) {
      return;
    }
    state = state.copyWith(month: DateTime(next.year, next.month));
    _persist();
  }

  void markPaid({
    required String tenantId,
    required String bedId,
    required String method,
  }) {
    _put(tenantId, RentMark(status: RentCollectionStatus.paid, method: method));
    if (!_isLiveMonth || bedId.isEmpty) {
      return;
    }
    final bed = ref
        .read(ownerBedsProvider)
        .where((item) => item.id == bedId)
        .firstOrNull;
    if (bed != null && bed.status == BedStatus.due) {
      ref.read(ownerBedsProvider.notifier).setStatus(bedId, BedStatus.paid);
    }
  }

  void markDueOn25(String tenantId) {
    _put(tenantId, const RentMark(status: RentCollectionStatus.dueOn25));
  }

  void markChargePending(String tenantId) {
    _put(tenantId, const RentMark(status: RentCollectionStatus.pending));
  }

  bool get _isLiveMonth =>
      state.month.year == _liveMonth.year &&
      state.month.month == _liveMonth.month;

  void _put(String tenantId, RentMark mark) {
    final marks = Map<String, RentMark>.of(state.marks);
    marks[RentLedger.keyFor(tenantId, state.month)] = mark;
    state = state.copyWith(marks: marks);
    _persist();
  }

  void _persist() {
    ref
        .read(localDataStoreProvider)
        .writeJson(LocalDataKeys.rentLedger, state.toJson());
  }
}

final rentRowsProvider = Provider<List<RentRow>>((ref) {
  final ledger = ref.watch(rentLedgerProvider);
  final pg = ref.watch(ownerPgProvider);
  final pgRooms = [
    for (final room in ref.watch(roomsProvider))
      if (room.pgId == pg.id) room,
  ];
  final roomIds = pgRooms.map((room) => room.id).toSet();
  final tenants = {
    for (final tenant in ref.watch(tenantsProvider)) tenant.id: tenant,
  };
  final rooms = {for (final room in pgRooms) room.id: room};
  final rows = <RentRow>[];

  for (final bed in ref.watch(ownerBedsProvider)) {
    if (!roomIds.contains(bed.roomId)) {
      continue;
    }
    final tenantId = bed.tenantId;
    if (tenantId == null || bed.status == BedStatus.vacant) {
      continue;
    }
    final tenant = tenants[tenantId];
    final room = rooms[bed.roomId];
    if (tenant == null || room == null) {
      continue;
    }
    final mark = ledger.marks[RentLedger.keyFor(tenant.id, ledger.month)];
    rows.add(
      RentRow(
        tenant: tenant,
        bed: bed,
        room: room,
        amount: tenant.rent + tenant.ebShare,
        status: mark?.status ?? _defaultRentStatus(bed, ledger.month),
        method: mark?.method,
      ),
    );
  }

  rows.sort((a, b) => a.bed.id.compareTo(b.bed.id));
  return rows;
});

RentCollectionStatus _defaultRentStatus(Bed bed, DateTime month) {
  final seeded = month.year == 2026 && month.month == 11;
  if (!seeded) {
    return RentCollectionStatus.pending;
  }
  return switch (bed.status) {
    BedStatus.paid => RentCollectionStatus.paid,
    BedStatus.due => RentCollectionStatus.dueOn25,
    BedStatus.notice || BedStatus.vacant => RentCollectionStatus.pending,
  };
}

final payLaterProvider =
    NotifierProvider<PayLaterNotifier, List<PayLaterRequest>>(
      PayLaterNotifier.new,
    );

class PayLaterNotifier extends PersistedListNotifier<PayLaterRequest> {
  @override
  String get storageKey => LocalDataKeys.payLaterRequests;

  @override
  List<PayLaterRequest> get defaultValues => List.of(MockData.payLaterRequests);

  @override
  PayLaterRequest decodeValue(Object? value) => PayLaterRequest.fromJson(value);

  @override
  Map<String, Object?> encodeValue(PayLaterRequest value) => value.toJson();

  void submit(PayLaterRequest request) {
    if (state.any((existing) => existing.id == request.id)) {
      return;
    }
    state = [request, ...state];
    persist();
  }

  bool approve(String id) {
    final request = state.where((item) => item.id == id).firstOrNull;
    if (request == null || request.status != PayLaterStatus.pending) {
      return false;
    }
    final bed = ref
        .read(ownerBedsProvider)
        .where((item) => item.id == request.bedId)
        .firstOrNull;
    if (bed == null || bed.tenantId == null) {
      return false;
    }
    final month = ref.read(rentLedgerProvider).month;
    ref
        .read(ownerBedsProvider.notifier)
        .markDue(request.bedId, DateTime(month.year, month.month, 25));
    ref.read(rentLedgerProvider.notifier).markDueOn25(request.tenantId);
    state = [
      for (final item in state)
        if (item.id == id)
          item.copyWith(status: PayLaterStatus.approved)
        else
          item,
    ];
    persist();
    return true;
  }

  bool reject(String id) {
    final request = state.where((item) => item.id == id).firstOrNull;
    if (request == null || request.status != PayLaterStatus.pending) {
      return false;
    }
    state = [
      for (final item in state)
        if (item.id == id)
          item.copyWith(status: PayLaterStatus.rejected)
        else
          item,
    ];
    persist();
    return true;
  }
}
