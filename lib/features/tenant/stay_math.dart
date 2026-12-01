import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/tenant/booking_quote.dart';

int? daysUntil(DateTime? end, DateTime today) {
  if (end == null) {
    return null;
  }
  return dateOnly(end).difference(dateOnly(today)).inDays;
}

/// The stay-end banner is shown on the last two days, including the end date.
String? stayEndBanner(DateTime? checkOut, DateTime today) {
  final left = daysUntil(checkOut, today);
  if (left == null || left < 0 || left > 2) {
    return null;
  }
  return 'Your stay ends on ${formatMonthDay(checkOut!)}';
}

String daysLeftLabel(int days) {
  if (days <= 0) {
    return 'Ends today';
  }
  if (days == 1) {
    return '1 day left';
  }
  return '$days days left';
}

double stayProgress(DateTime checkIn, DateTime checkOut, DateTime today) {
  final start = dateOnly(checkIn);
  final end = dateOnly(checkOut);
  final total = end.difference(start).inDays;
  if (total <= 0) {
    return 1;
  }
  final elapsed = dateOnly(today).difference(start).inDays;
  return (elapsed / total).clamp(0, 1).toDouble();
}

DateTime noticeCheckout(DateTime today) {
  return dateOnly(today).add(const Duration(days: 30));
}

DateTime latestPromiseDate(DateTime today) {
  return dateOnly(today).add(const Duration(days: 7));
}

class RentReceipt {
  const RentReceipt({
    required this.id,
    required this.month,
    required this.rent,
    required this.ebShare,
  });

  final String id;
  final DateTime month;
  final int rent;
  final int ebShare;

  int get total => rent + ebShare;
}

List<RentReceipt> rentReceipts({
  required DateTime checkIn,
  required DateTime today,
  required int rent,
  required int ebShare,
  required bool currentMonthPaid,
}) {
  final start = DateTime(checkIn.year, checkIn.month);
  final end = DateTime(today.year, today.month);
  final receipts = <RentReceipt>[];
  var cursor = start;
  while (!cursor.isAfter(end)) {
    final isCurrent = cursor.year == end.year && cursor.month == end.month;
    if (!isCurrent || currentMonthPaid) {
      receipts.add(
        RentReceipt(
          id: 'rcpt_${cursor.year}_${cursor.month}',
          month: cursor,
          rent: rent,
          ebShare: ebShare,
        ),
      );
    }
    cursor = DateTime(cursor.year, cursor.month + 1);
  }
  return receipts.reversed.toList();
}

enum BookingWhen { upcoming, active, past }

BookingWhen bookingWhen(Booking booking, DateTime today) {
  final day = dateOnly(today);
  if (booking.status == BookingStatus.cancelled) {
    return BookingWhen.past;
  }
  final end = booking.checkOut == null ? null : dateOnly(booking.checkOut!);
  if (end != null && end.isBefore(day)) {
    return BookingWhen.past;
  }
  final start = dateOnly(booking.moveIn);
  if (start.isAfter(day) || booking.status == BookingStatus.requested) {
    return BookingWhen.upcoming;
  }
  return BookingWhen.active;
}
