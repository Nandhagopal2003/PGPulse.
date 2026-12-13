import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/data/local_data_store.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/leave_request.dart';
import 'package:pgpulse/data/models/pg_listing.dart';
import 'package:pgpulse/data/models/rent_ledger.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/models/tenant.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/warden/warden_models.dart';
import 'package:pgpulse/features/warden/warden_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('business and warden data survive provider recreation', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final store = LocalDataStore(preferences);
    final overrides = [localDataStoreProvider.overrideWithValue(store)];

    final first = ProviderContainer(overrides: overrides);
    first.read(planProvider.notifier).setPlan(PgPlan.pro);
    final secondPg = MockData.ownerPg.copyWith(
      id: 'pg_persistence_test',
      name: 'Persistence PG',
      area: 'Porur',
      address: '18 Mount Road, Porur, Chennai',
      floors: 2,
      totalBeds: 0,
      bedsAvailable: 0,
    );
    expect(first.read(ownerPgsProvider.notifier).add(secondPg), isTrue);
    expect(
      first
          .read(roomsProvider.notifier)
          .addRoom(
            const Room(
              id: 'pg_persistence_test_101',
              pgId: 'pg_persistence_test',
              floor: 1,
              number: '101',
              sharing: SharingType.two,
            ),
          ),
      isTrue,
    );
    first
        .read(ownerBedsProvider.notifier)
        .assignTenant(
          Tenant(
            id: 'tenant_104B',
            name: 'Hari',
            phone: '9841011999',
            rent: 7500,
            ebShare: 500,
            checkIn: DateTime(2026, 12, 1),
            bedId: '104B',
            pgId: 'pg_balaji',
          ),
        );
    first.read(pgListingsProvider.notifier).approve('pg_pending_malar');
    first
        .read(complaintsProvider.notifier)
        .setStatus('cmp_wifi', ComplaintStatus.resolved);
    first
        .read(complaintsProvider.notifier)
        .raise(
          pgId: 'pg_guindy',
          tenantId: 'booking_local_test',
          tenantName: 'Hari',
          roomId: 'A1',
          roomNumber: 'A1',
          assignedWardenId: Complaint.unassignedWardenId,
          category: ComplaintCategory.general,
          title: 'Water issue',
          detail: 'No water in the bathroom.',
        );
    final tenantComplaint = first
        .read(complaintsProvider)
        .firstWhere((complaint) => complaint.title == 'Water issue');
    first
        .read(complaintsProvider.notifier)
        .setStatus(tenantComplaint.id, ComplaintStatus.inProgress);
    first
        .read(bookingsProvider.notifier)
        .request(
          Booking(
            id: 'booking_local_test',
            pgId: 'pg_guindy',
            pgName: 'Guindy Gate PG',
            guestName: 'Hari',
            phone: '9841011999',
            sharing: SharingType.one,
            ac: false,
            status: BookingStatus.requested,
            moveIn: DateTime(2026, 12, 8),
            rent: 11000,
          ),
        );
    final leaveRequest = LeaveRequest(
      id: 'leave_persistence_test',
      pgId: 'pg_balaji',
      bookingId: 'booking_local_test',
      tenantName: 'Hari',
      tenantPhone: '9841011999',
      bedId: '101A',
      roomNumber: '101',
      requestedMoveOut: DateTime(2026, 12, 20),
      reason: 'Job change',
      remarks: 'Please confirm.',
      status: LeaveRequestStatus.pending,
      createdAt: DateTime(2026, 12, 13),
      updatedAt: DateTime(2026, 12, 13),
    );
    expect(
      first.read(leaveRequestsProvider.notifier).submit(leaveRequest),
      isTrue,
    );
    first.read(savedPgsProvider.notifier).toggle('pg_guindy');
    first
        .read(staffProvider.notifier)
        .add(
          name: 'Raja',
          phone: '9841011000',
          building: "Sri Balaji Men's PG",
          pgId: 'pg_balaji',
        );
    first
        .read(rentLedgerProvider.notifier)
        .markPaid(tenantId: 'tenant_101A', bedId: '101A', method: 'UPI');
    first.read(payLaterProvider.notifier).reject('pl_arun');
    first
        .read(gateLogProvider.notifier)
        .add(
          personName: 'Raja',
          roomNumber: '104',
          arriving: true,
          pgId: 'pg_balaji',
        );
    first
        .read(visitorLogProvider.notifier)
        .add(name: 'Bala', roomNumber: '104', pgId: 'pg_balaji');
    first
        .read(ebReadingsProvider.notifier)
        .save(
          roomNumber: '104',
          units: 245,
          pgId: 'pg_balaji',
          submittedBy: '9841011000',
        );
    final readingId = first
        .read(ebReadingsProvider)
        .firstWhere((reading) => reading.units == 245)
        .id;
    expect(
      first
          .read(ebReadingsProvider.notifier)
          .review(readingId, EbReadingStatus.approved),
      isTrue,
    );
    expect(
      first
          .read(ebReadingsProvider.notifier)
          .review(readingId, EbReadingStatus.rejected),
      isFalse,
    );
    first.read(roomTasksProvider.notifier).setCleaned('101', true);
    await store.flush();
    first.dispose();

    final restored = ProviderContainer(overrides: overrides);
    addTearDown(restored.dispose);

    expect(
      restored
          .read(ownerBedsProvider)
          .singleWhere((bed) => bed.id == '104B')
          .tenantId,
      'tenant_104B',
    );
    expect(
      restored
          .read(ownerPgsProvider)
          .any((pg) => pg.id == 'pg_persistence_test'),
      isTrue,
    );
    expect(restored.read(selectedOwnerPgIdProvider), 'pg_persistence_test');
    expect(
      restored
          .read(roomsProvider)
          .any((room) => room.id == 'pg_persistence_test_101'),
      isTrue,
    );
    expect(
      restored
          .read(tenantsProvider)
          .singleWhere((tenant) => tenant.id == 'tenant_104B')
          .name,
      'Hari',
    );
    expect(
      restored
          .read(pgListingsProvider)
          .singleWhere((listing) => listing.pg.id == 'pg_pending_malar')
          .status,
      PgListingStatus.live,
    );
    expect(
      restored
          .read(complaintsProvider)
          .singleWhere((complaint) => complaint.id == 'cmp_wifi')
          .status,
      ComplaintStatus.resolved,
    );
    expect(
      restored
          .read(complaintsProvider)
          .singleWhere((complaint) => complaint.title == 'Water issue')
          .status,
      ComplaintStatus.inProgress,
    );
    expect(
      restored
          .read(bookingsProvider)
          .any((booking) => booking.id == 'booking_local_test'),
      isTrue,
    );
    expect(
      restored
          .read(leaveRequestsProvider)
          .singleWhere((request) => request.id == leaveRequest.id)
          .status,
      LeaveRequestStatus.pending,
    );
    expect(restored.read(savedPgsProvider), contains('pg_guindy'));
    expect(
      restored
          .read(staffProvider)
          .any((member) => member.phone == '9841011000'),
      isTrue,
    );
    expect(restored.read(planProvider), PgPlan.pro);
    expect(
      restored
          .read(rentLedgerProvider)
          .marks[RentLedger.keyFor('tenant_101A', DateTime(2026, 11))]
          ?.method,
      'UPI',
    );
    expect(
      restored
          .read(payLaterProvider)
          .singleWhere((request) => request.id == 'pl_arun')
          .status,
      PayLaterStatus.rejected,
    );
    expect(
      restored.read(gateLogProvider).any((event) => event.personName == 'Raja'),
      isTrue,
    );
    expect(
      restored.read(visitorLogProvider).any((visit) => visit.name == 'Bala'),
      isTrue,
    );
    final restoredReading = restored
        .read(ebReadingsProvider)
        .firstWhere((reading) => reading.units == 245);
    expect(restoredReading.roomNumber, '104');
    expect(restoredReading.pgId, 'pg_balaji');
    expect(restoredReading.submittedBy, '9841011000');
    expect(restoredReading.status, EbReadingStatus.approved);
    expect(
      restored
          .read(roomTasksProvider)
          .singleWhere((task) => task.roomId == '101')
          .cleaned,
      isTrue,
    );
  });

  test('corrupt stored records report the error and use sample data', () async {
    SharedPreferences.setMockInitialValues({
      LocalDataKeys.beds: '{not valid json',
    });
    final preferences = await SharedPreferences.getInstance();
    final originalHandler = FlutterError.onError;
    var reported = false;
    FlutterError.onError = (_) => reported = true;
    addTearDown(() => FlutterError.onError = originalHandler);

    final container = ProviderContainer(
      overrides: [
        localDataStoreProvider.overrideWithValue(LocalDataStore(preferences)),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(ownerBedsProvider), hasLength(MockData.beds.length));
    expect(reported, isTrue);
  });

  test('clearAll removes saved local business data', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final store = LocalDataStore(preferences);
    store.writeJson(LocalDataKeys.rooms, [
      {'id': 'local-room'},
    ]);

    await store.clearAll();

    expect(preferences.getString(LocalDataKeys.rooms), isNull);
  });
}
