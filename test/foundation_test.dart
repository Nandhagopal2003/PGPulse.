import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/tenant.dart';
import 'package:pgpulse/data/providers.dart';

void main() {
  test('formats rupees in Indian grouping', () {
    expect(formatInr(6500), '₹6,500');
    expect(formatInr(7500), '₹7,500');
    expect(formatInr(100000), '₹1,00,000');
  });

  test('owner PG has the promised bed mix', () {
    expect(MockData.rooms, hasLength(11));
    expect(MockData.beds, hasLength(30));
    expect(MockData.listings, hasLength(8));
    expect(
      MockData.beds.where((bed) => bed.status == BedStatus.paid),
      hasLength(18),
    );
    expect(
      MockData.beds.where((bed) => bed.status == BedStatus.due),
      hasLength(4),
    );
    expect(
      MockData.beds.where((bed) => bed.status == BedStatus.notice),
      hasLength(3),
    );
    expect(
      MockData.beds.where((bed) => bed.status == BedStatus.vacant),
      hasLength(5),
    );
    expect(MockData.tenants, hasLength(25));
    expect(MockData.ownerPg.name, "Sri Balaji Men's PG");
    expect(MockData.ownerPg.area, 'Ambattur');

    final tenantsById = {
      for (final tenant in MockData.tenants) tenant.id: tenant,
    };
    for (final bed in MockData.beds) {
      if (bed.status == BedStatus.vacant) {
        expect(bed.tenantId, isNull);
        continue;
      }
      final tenant = tenantsById[bed.tenantId];
      expect(tenant, isNotNull);
      expect(tenant!.bedId, bed.id);
      expect(tenant.rent, inInclusiveRange(6000, 7500));
      expect(tenant.ebShare, greaterThan(0));
      expect(tenant.name, isNotEmpty);
      expect(tenant.phone, hasLength(10));
      if (bed.status == BedStatus.due) {
        expect(bed.rentDueDate, DateTime(2026, 11, 25));
        expect(tenant.checkOut, isNull);
      }
      if (bed.status == BedStatus.notice) {
        expect(tenant.checkOut, isNotNull);
      }
      if (bed.status == BedStatus.paid) {
        expect(tenant.left, isFalse);
      }
    }

    final areas = MockData.listings.map((pg) => pg.area).toSet();
    expect(areas, containsAll(['Ambattur', 'Thoraipakkam', 'Tambaram']));
  });

  test('bed status changes update the owner PG vacancy', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(ownerPgProvider).bedsAvailable, 5);
    container
        .read(ownerBedsProvider.notifier)
        .setStatus('101A', BedStatus.vacant);

    expect(
      container
          .read(ownerBedsProvider)
          .where((bed) => bed.status == BedStatus.vacant),
      hasLength(6),
    );
    expect(container.read(ownerPgProvider).bedsAvailable, 6);
    expect(container.read(listingsProvider).first.bedsAvailable, 6);
    final arun = container
        .read(tenantsProvider)
        .firstWhere((tenant) => tenant.bedId == '101A');
    expect(arun.left, isTrue);
  });

  test('assigning a vacant bed marks it paid', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container
        .read(ownerBedsProvider.notifier)
        .assignTenant(
          Tenant(
            id: 'tenant_104B',
            name: 'Hari',
            phone: '9841011999',
            rent: 7500,
            ebShare: 500,
            checkIn: DateTime(2026, 11, 30),
            checkOut: DateTime(2027, 5, 30),
            bedId: '104B',
            pgId: 'pg_balaji',
          ),
        );

    final bed = container
        .read(ownerBedsProvider)
        .firstWhere((item) => item.id == '104B');
    expect(bed.status, BedStatus.paid);
    expect(bed.tenantId, 'tenant_104B');
    expect(container.read(ownerPgProvider).bedsAvailable, 4);
    expect(
      container.read(tenantsProvider).any((tenant) => tenant.name == 'Hari'),
      isTrue,
    );
  });
}
