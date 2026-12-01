import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/data/models/enums.dart';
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
}
