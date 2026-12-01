import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pay_later_request.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/models/pg_listing.dart';
import 'package:pgpulse/data/models/rent_ledger.dart';
import 'package:pgpulse/data/models/rent_row.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/models/staff_member.dart';
import 'package:pgpulse/data/models/tenant.dart';

final ownerBedsProvider = NotifierProvider<OwnerBedsNotifier, List<Bed>>(
  OwnerBedsNotifier.new,
);

class OwnerBedsNotifier extends Notifier<List<Bed>> {
  @override
  List<Bed> build() => List<Bed>.of(MockData.beds);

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
  }

  void assignTenant(Tenant tenant) {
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
  }
}

class TenantsNotifier extends Notifier<List<Tenant>> {
  @override
  List<Tenant> build() => List<Tenant>.of(MockData.tenants);

  void upsert(Tenant tenant) {
    state = [
      for (final current in state)
        if (current.id != tenant.id &&
            (current.left || current.bedId != tenant.bedId))
          current,
      tenant,
    ];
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
  }

  void setCheckOut(String tenantId, DateTime checkOut) {
    final day = DateTime(checkOut.year, checkOut.month, checkOut.day);
    state = [
      for (final tenant in state)
        if (tenant.id == tenantId) tenant.copyWith(checkOut: day) else tenant,
    ];
  }

  void clearCheckout(String bedId) {
    state = [
      for (final tenant in state)
        if (tenant.bedId == bedId && !tenant.left)
          tenant.copyWith(clearCheckOut: true)
        else
          tenant,
    ];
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
  }
}

final ownerPgProvider = Provider<Pg>((ref) {
  final beds = ref.watch(ownerBedsProvider);
  final vacant = beds.where((bed) => bed.status == BedStatus.vacant).length;
  return MockData.ownerPg.copyWith(
    bedsAvailable: vacant,
    totalBeds: beds.length,
  );
});

final pgListingsProvider =
    NotifierProvider<PgListingsNotifier, List<PgListing>>(
      PgListingsNotifier.new,
    );

class PgListingsNotifier extends Notifier<List<PgListing>> {
  @override
  List<PgListing> build() => [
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

  bool _review(
    String id,
    PgListingStatus status, {
    String? rejectionReason,
  }) {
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
    return true;
  }
}

final listingsProvider = Provider<List<Pg>>((ref) {
  final owner = ref.watch(ownerPgProvider);
  return [
    for (final listing in ref.watch(pgListingsProvider))
      if (listing.status == PgListingStatus.live)
        listing.pg.id == owner.id ? owner : listing.pg,
  ];
});

final roomsProvider = Provider<List<Room>>((ref) => MockData.rooms);

final tenantsProvider = NotifierProvider<TenantsNotifier, List<Tenant>>(
  TenantsNotifier.new,
);

final complaintsProvider =
    NotifierProvider<ComplaintsNotifier, List<Complaint>>(
      ComplaintsNotifier.new,
    );

class ComplaintsNotifier extends Notifier<List<Complaint>> {
  @override
  List<Complaint> build() => List.of(MockData.complaints);

  void raise({
    required String pgId,
    required String tenantId,
    required String tenantName,
    required String roomNumber,
    required String title,
    required String detail,
  }) {
    final now = DateTime.now();
    state = [
      Complaint(
        id: 'cmp_${now.millisecondsSinceEpoch}',
        pgId: pgId,
        tenantId: tenantId,
        tenantName: tenantName,
        roomNumber: roomNumber,
        title: title,
        detail: detail,
        status: ComplaintStatus.open,
        createdAt: DateTime(now.year, now.month, now.day),
      ),
      ...state,
    ];
  }

  void setStatus(String id, ComplaintStatus status) {
    state = [
      for (final complaint in state)
        if (complaint.id == id)
          complaint.copyWith(status: status)
        else
          complaint,
    ];
  }
}

enum PgPlan { free, pro }

final planProvider = NotifierProvider<PlanNotifier, PgPlan>(PlanNotifier.new);

class PlanNotifier extends Notifier<PgPlan> {
  @override
  PgPlan build() => PgPlan.free;

  void upgrade() => state = PgPlan.pro;
}

final staffProvider = NotifierProvider<StaffNotifier, List<StaffMember>>(
  StaffNotifier.new,
);

class StaffNotifier extends Notifier<List<StaffMember>> {
  @override
  List<StaffMember> build() => const [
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

  void add({
    required String name,
    required String phone,
    required String building,
  }) {
    state = [
      ...state,
      StaffMember(
        id: 'staff_${phone}_$name',
        name: name,
        phone: phone,
        building: building,
      ),
    ];
  }

  void remove(String id) {
    state = [
      for (final member in state)
        if (member.id != id) member,
    ];
  }
}

final bookingsProvider = NotifierProvider<BookingsNotifier, List<Booking>>(
  BookingsNotifier.new,
);

class BookingsNotifier extends Notifier<List<Booking>> {
  @override
  List<Booking> build() => List.of(MockData.bookings);

  void request(Booking booking) {
    state = [booking, ...state];
  }
}

final savedPgsProvider = NotifierProvider<SavedPgsNotifier, Set<String>>(
  SavedPgsNotifier.new,
);

class SavedPgsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void toggle(String pgId) {
    if (state.contains(pgId)) {
      state = {
        for (final id in state)
          if (id != pgId) id,
      };
    } else {
      state = {...state, pgId};
    }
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
  RentLedger build() => RentLedger(month: _liveMonth, marks: {});

  void shiftMonth(int delta) {
    final next = DateTime(state.month.year, state.month.month + delta);
    if (next.isBefore(_earliest) || next.isAfter(_latest)) {
      return;
    }
    state = state.copyWith(month: DateTime(next.year, next.month));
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
  }
}

final rentRowsProvider = Provider<List<RentRow>>((ref) {
  final ledger = ref.watch(rentLedgerProvider);
  final tenants = {
    for (final tenant in ref.watch(tenantsProvider)) tenant.id: tenant,
  };
  final rooms = {for (final room in ref.watch(roomsProvider)) room.id: room};
  final rows = <RentRow>[];

  for (final bed in ref.watch(ownerBedsProvider)) {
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

class PayLaterNotifier extends Notifier<List<PayLaterRequest>> {
  @override
  List<PayLaterRequest> build() => List.of(MockData.payLaterRequests);

  void submit(PayLaterRequest request) {
    state = [request, ...state];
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
    return true;
  }
}
