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
