import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/leave_request.dart';
import 'package:pgpulse/data/providers.dart';

void main() {
  test('confirming check-out keeps the tenant as left', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(ownerBedsProvider.notifier).markVacant('103C');

    final harish = container
        .read(tenantsProvider)
        .firstWhere((tenant) => tenant.name == 'Harish');
    expect(harish.left, isTrue);
    expect(harish.checkOut, isNotNull);
    expect(
      container
          .read(ownerBedsProvider)
          .firstWhere((bed) => bed.id == '103C')
          .status,
      BedStatus.vacant,
    );
  });

  test('still staying clears notice and keeps the bed occupied', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(tenantsProvider.notifier).clearCheckout('202A');
    container
        .read(ownerBedsProvider.notifier)
        .setStatus('202A', BedStatus.paid);
    container
        .read(rentLedgerProvider.notifier)
        .markChargePending('tenant_202A');

    final murugan = container
        .read(tenantsProvider)
        .firstWhere((tenant) => tenant.name == 'Murugan');
    expect(murugan.left, isFalse);
    expect(murugan.checkOut, isNull);
    expect(
      container
          .read(ownerBedsProvider)
          .firstWhere((bed) => bed.id == '202A')
          .status,
      BedStatus.paid,
    );
    expect(
      container
          .read(rentRowsProvider)
          .firstWhere((row) => row.bed.id == '202A')
          .status,
      RentCollectionStatus.pending,
    );
  });

  test('complaint status can be updated', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container
        .read(complaintsProvider.notifier)
        .setStatus('cmp_wifi', ComplaintStatus.resolved);

    expect(
      container
          .read(complaintsProvider)
          .firstWhere((item) => item.id == 'cmp_wifi')
          .status,
      ComplaintStatus.resolved,
    );
  });

  test(
    'leave request approval does not vacate until move-out is confirmed',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final now = DateTime(2026, 12, 13);
      final request = LeaveRequest(
        id: 'leave_test',
        pgId: 'pg_balaji',
        bookingId: 'booking_test',
        tenantName: 'Arun',
        tenantPhone: '9000000002',
        bedId: '101A',
        roomNumber: '101',
        requestedMoveOut: DateTime(2026, 12, 20),
        reason: 'Job change',
        remarks: '',
        status: LeaveRequestStatus.pending,
        createdAt: now,
        updatedAt: now,
      );

      expect(
        container.read(leaveRequestsProvider.notifier).submit(request),
        isTrue,
      );
      expect(
        container
            .read(ownerBedsProvider)
            .singleWhere((bed) => bed.id == '101A')
            .status,
        BedStatus.paid,
      );

      expect(
        container
            .read(leaveRequestsProvider.notifier)
            .approve(request.id, 'Approved for the requested date.'),
        isTrue,
      );
      expect(
        container
            .read(ownerBedsProvider)
            .singleWhere((bed) => bed.id == '101A')
            .status,
        BedStatus.paid,
      );

      expect(
        container.read(leaveRequestsProvider.notifier).complete(request.id),
        isTrue,
      );
      expect(
        container
            .read(leaveRequestsProvider)
            .singleWhere((item) => item.id == request.id)
            .status,
        LeaveRequestStatus.completed,
      );
      expect(
        container
            .read(ownerBedsProvider)
            .singleWhere((bed) => bed.id == '101A')
            .status,
        BedStatus.vacant,
      );
    },
  );

  test('owner complaint response is persisted in the complaint model', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container
        .read(complaintsProvider.notifier)
        .respond(
          'cmp_wifi',
          ComplaintStatus.inProgress,
          'The router technician has been assigned.',
        );

    final complaint = container
        .read(complaintsProvider)
        .singleWhere((item) => item.id == 'cmp_wifi');
    expect(complaint.status, ComplaintStatus.inProgress);
    expect(complaint.response, 'The router technician has been assigned.');
    expect(complaint.respondedAt, isNotNull);
  });
}
