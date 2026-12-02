import 'package:pgpulse/data/models/enums.dart';

class PayLaterRequest {
  const PayLaterRequest({
    required this.id,
    required this.pgId,
    required this.tenantId,
    required this.bedId,
    required this.tenantName,
    required this.amount,
    required this.reason,
    required this.requestedOn,
    required this.status,
    this.promiseDate,
    this.holdFee = 0,
  });

  final String id;
  final String pgId;
  final String tenantId;
  final String bedId;
  final String tenantName;
  final int amount;
  final String reason;
  final DateTime requestedOn;
  final PayLaterStatus status;
  final DateTime? promiseDate;
  final int holdFee;

  Map<String, Object?> toJson() => {
    'id': id,
    'pgId': pgId,
    'tenantId': tenantId,
    'bedId': bedId,
    'tenantName': tenantName,
    'amount': amount,
    'reason': reason,
    'requestedOn': requestedOn.toIso8601String(),
    'status': status.name,
    'promiseDate': promiseDate?.toIso8601String(),
    'holdFee': holdFee,
  };

  factory PayLaterRequest.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return PayLaterRequest(
      id: json['id'] as String,
      pgId: json['pgId'] as String,
      tenantId: json['tenantId'] as String,
      bedId: json['bedId'] as String,
      tenantName: json['tenantName'] as String,
      amount: json['amount'] as int,
      reason: json['reason'] as String,
      requestedOn: DateTime.parse(json['requestedOn'] as String),
      status: PayLaterStatus.values.byName(json['status'] as String),
      promiseDate: json['promiseDate'] == null
          ? null
          : DateTime.parse(json['promiseDate'] as String),
      holdFee: json['holdFee'] as int,
    );
  }

  PayLaterRequest copyWith({PayLaterStatus? status}) {
    return PayLaterRequest(
      id: id,
      pgId: pgId,
      tenantId: tenantId,
      bedId: bedId,
      tenantName: tenantName,
      amount: amount,
      reason: reason,
      requestedOn: requestedOn,
      status: status ?? this.status,
      promiseDate: promiseDate,
      holdFee: holdFee,
    );
  }
}
