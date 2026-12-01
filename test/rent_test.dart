import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/owner/eb_split.dart';
import 'package:pgpulse/features/owner/reminder_text.dart';

void main() {
  test('reminder includes rent, EB, due date and UPI in both languages', () {
    final due = DateTime(2026, 11, 25);
    final english = rentReminder(
      language: ReminderLanguage.english,
      name: 'Arun',
      rent: 6500,
      ebShare: 500,
      dueDate: due,
    );
    final tamil = rentReminder(
      language: ReminderLanguage.tamil,
      name: 'Arun',
      rent: 6500,
      ebShare: 500,
      dueDate: due,
    );

    for (final message in [english, tamil]) {
      expect(message, contains('Arun'));
      expect(message, contains(formatInr(6500)));
      expect(message, contains(formatInr(500)));
      expect(message, contains(formatInr(7000)));
      expect(message, contains(formatDate(due)));
      expect(message, contains('ramesh@okicici'));
    }
    expect(tamil, contains('வாடகை'));
    expect(english, contains('EB share'));
  });

  test('EB split divides the bill across roommates', () {
    final split = calculateEbSplit(
      previous: 12450,
      current: 12680,
      rate: 8,
      roommates: 3,
    );
    expect(split, isNotNull);
    expect(split!.units, 230);
    expect(split.total, 1840);
    expect(split.shares, [614, 613, 613]);
    expect(
      calculateEbSplit(previous: 10, current: 10, rate: 8, roommates: 2),
      isNull,
    );
  });

  test('marking a due tenant paid updates the ledger and the bed', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final before = container
        .read(rentRowsProvider)
        .firstWhere((row) => row.tenant.name == 'Manoj');
    expect(before.status, RentCollectionStatus.dueOn25);

    container
        .read(rentLedgerProvider.notifier)
        .markPaid(
          tenantId: before.tenant.id,
          bedId: before.bed.id,
          method: 'UPI',
        );

    final after = container
        .read(rentRowsProvider)
        .firstWhere((row) => row.tenant.name == 'Manoj');
    expect(after.status, RentCollectionStatus.paid);
    expect(after.method, 'UPI');
    expect(
      container
          .read(ownerBedsProvider)
          .firstWhere((bed) => bed.id == '102B')
          .status,
      BedStatus.paid,
    );
  });

  test('approving pay later turns the bed due on the 25th', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final approved = container
        .read(payLaterProvider.notifier)
        .approve('pl_arun');
    expect(approved, isTrue);

    final bed = container
        .read(ownerBedsProvider)
        .firstWhere((item) => item.id == '101A');
    expect(bed.status, BedStatus.due);
    expect(bed.rentDueDate, DateTime(2026, 11, 25));
    expect(
      container
          .read(rentRowsProvider)
          .firstWhere((row) => row.bed.id == '101A')
          .status,
      RentCollectionStatus.dueOn25,
    );
    expect(
      container
          .read(payLaterProvider)
          .firstWhere((item) => item.id == 'pl_arun')
          .status,
      PayLaterStatus.approved,
    );
  });

  test('rejecting pay later leaves the bed unchanged', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(payLaterProvider.notifier).reject('pl_suresh'),
      isTrue,
    );
    expect(
      container
          .read(ownerBedsProvider)
          .firstWhere((bed) => bed.id == '102A')
          .status,
      BedStatus.paid,
    );
  });

  test('adding EB increases the amount a paid tenant still owes', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final before = container
        .read(rentRowsProvider)
        .firstWhere((row) => row.tenant.name == 'Karthik');
    container.read(tenantsProvider.notifier).addEbShare(before.tenant.id, 400);
    container
        .read(rentLedgerProvider.notifier)
        .markChargePending(before.tenant.id);

    final after = container
        .read(rentRowsProvider)
        .firstWhere((row) => row.tenant.name == 'Karthik');
    expect(after.amount, before.amount + 400);
    expect(after.status, RentCollectionStatus.pending);
  });

  test('another month starts with every occupied bed pending', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(rentLedgerProvider.notifier).shiftMonth(1);
    final rows = container.read(rentRowsProvider);
    expect(rows, isNotEmpty);
    expect(
      rows.every((row) => row.status == RentCollectionStatus.pending),
      isTrue,
    );
  });
}
