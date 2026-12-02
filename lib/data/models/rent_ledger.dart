import 'package:pgpulse/data/models/enums.dart';

class RentMark {
  const RentMark({required this.status, this.method});

  final RentCollectionStatus status;
  final String? method;

  Map<String, Object?> toJson() => {'status': status.name, 'method': method};

  factory RentMark.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return RentMark(
      status: RentCollectionStatus.values.byName(json['status'] as String),
      method: json['method'] as String?,
    );
  }
}

class RentLedger {
  const RentLedger({required this.month, required this.marks});

  final DateTime month;
  final Map<String, RentMark> marks;

  Map<String, Object?> toJson() => {
    'month': month.toIso8601String(),
    'marks': {
      for (final entry in marks.entries) entry.key: entry.value.toJson(),
    },
  };

  factory RentLedger.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    final markValues = Map<String, dynamic>.from(json['marks'] as Map);
    return RentLedger(
      month: DateTime.parse(json['month'] as String),
      marks: {
        for (final entry in markValues.entries)
          entry.key: RentMark.fromJson(entry.value),
      },
    );
  }

  static String keyFor(String tenantId, DateTime month) {
    return '$tenantId|${month.year}-${month.month}';
  }

  RentLedger copyWith({DateTime? month, Map<String, RentMark>? marks}) {
    return RentLedger(month: month ?? this.month, marks: marks ?? this.marks);
  }
}
