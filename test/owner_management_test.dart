import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/models/tenant.dart';
import 'package:pgpulse/data/providers.dart';

void main() {
  test('Free and Pro plans enforce local building limits', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final buildings = container.read(ownerPgsProvider.notifier);
    final secondPg = MockData.ownerPg.copyWith(
      id: 'pg_second_local',
      name: 'Second PG',
      area: 'Porur',
      address: '18 Mount Road, Porur, Chennai',
      floors: 2,
      totalBeds: 0,
      bedsAvailable: 0,
    );

    expect(buildings.add(secondPg), isFalse);
    container.read(planProvider.notifier).setPlan(PgPlan.pro);
    expect(buildings.add(secondPg), isTrue);
    expect(container.read(selectedOwnerPgIdProvider), secondPg.id);
    expect(container.read(ownerPgProvider).name, 'Second PG');

    const room = Room(
      id: 'pg_second_local_101',
      pgId: 'pg_second_local',
      floor: 1,
      number: '101',
      sharing: SharingType.two,
    );
    expect(container.read(roomsProvider.notifier).addRoom(room), isTrue);
    expect(
      container.read(ownerBedsProvider).where((bed) => bed.roomId == room.id),
      hasLength(2),
    );
    expect(buildings.remove(secondPg.id), isTrue);
    expect(container.read(selectedOwnerPgIdProvider), MockData.ownerPg.id);
    expect(
      container.read(roomsProvider).any((item) => item.id == room.id),
      isFalse,
    );
  });

  test('room changes create beds and protect occupied beds', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(planProvider.notifier).setPlan(PgPlan.pro);
    final rooms = container.read(roomsProvider.notifier);
    const newRoom = Room(
      id: '305',
      pgId: 'pg_balaji',
      floor: 3,
      number: '305',
      sharing: SharingType.two,
    );

    expect(rooms.addRoom(newRoom), isTrue);
    expect(
      container
          .read(ownerBedsProvider)
          .where((bed) => bed.roomId == '305')
          .map((bed) => bed.id),
      ['305A', '305B'],
    );
    expect(rooms.addRoom(newRoom), isFalse);

    expect(
      container
          .read(ownerBedsProvider.notifier)
          .assignTenant(
            Tenant(
              id: 'tenant_305B',
              name: 'Raja',
              phone: '9841011999',
              rent: 6500,
              ebShare: 0,
              checkIn: DateTime(2026, 12, 1),
              bedId: '305B',
              pgId: 'pg_balaji',
            ),
          ),
      isTrue,
    );

    expect(
      rooms.updateRoom(newRoom.copyWith(sharing: SharingType.one)),
      isFalse,
    );
    expect(rooms.removeRoom('305'), isFalse);

    container
        .read(ownerBedsProvider.notifier)
        .setStatus('305B', BedStatus.vacant);
    expect(
      rooms.updateRoom(newRoom.copyWith(sharing: SharingType.one)),
      isTrue,
    );
    expect(rooms.removeRoom('305'), isTrue);
    expect(
      container.read(roomsProvider).any((room) => room.id == '305'),
      isFalse,
    );
    expect(
      container.read(ownerBedsProvider).any((Bed bed) => bed.id == '305A'),
      isFalse,
    );
  });
}
