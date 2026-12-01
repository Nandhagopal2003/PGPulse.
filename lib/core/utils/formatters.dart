import 'package:intl/intl.dart';

String formatInr(num amount) {
  final formatted = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  ).format(amount);
  return formatted.replaceAll('\u00A0', '').replaceAll(' ', '');
}

String formatDate(DateTime date) {
  return DateFormat('d MMM yyyy').format(date);
}

String formatMonthDay(DateTime date) {
  return DateFormat('MMM d').format(date);
}

String formatMonth(DateTime date) {
  return DateFormat('MMMM yyyy').format(date);
}

String formatTime(DateTime date) {
  return DateFormat('h:mm a').format(date);
}

String formatPhone(String phone) {
  if (phone.length != 10) {
    return phone;
  }
  return '${phone.substring(0, 5)} ${phone.substring(5)}';
}
