import 'package:pgpulse/data/models/enums.dart';

class RentMark {
  const RentMark({required this.status, this.method});

  final RentCollectionStatus status;
  final String? method;
}

class RentLedger {
  const RentLedger({required this.month, required this.marks});

  final DateTime month;
  final Map<String, RentMark> marks;

  static String keyFor(String tenantId, DateTime month) {
    return '$tenantId|${month.year}-${month.month}';
  }

  RentLedger copyWith({DateTime? month, Map<String, RentMark>? marks}) {
    return RentLedger(month: month ?? this.month, marks: marks ?? this.marks);
  }
}
