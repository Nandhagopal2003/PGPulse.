import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/core/utils/formatters.dart';

enum ReminderLanguage { english, tamil }

String rentReminder({
  required ReminderLanguage language,
  required String name,
  required int rent,
  required int ebShare,
  required DateTime dueDate,
  String upiId = AppConstants.ownerUpiId,
}) {
  final due = formatDate(dueDate);
  final rentText = formatInr(rent);
  final ebText = formatInr(ebShare);
  final totalText = formatInr(rent + ebShare);
  return switch (language) {
    ReminderLanguage.english =>
      'Hello $name, this is Ramesh from Sri Balaji Men\'s PG. '
          'Your rent is $rentText and your EB share is $ebText. '
          'Total $totalText is due on $due. '
          'Pay to UPI $upiId. Thank you.',
    ReminderLanguage.tamil =>
      'வணக்கம் $name, நான் ரமேஷ், Sri Balaji Men\'s PG. '
          'உங்கள் வாடகை $rentText. EB பங்கு $ebText. '
          'மொத்தம் $totalText. கடைசி தேதி $due. '
          'UPI: $upiId. நன்றி.',
  };
}
