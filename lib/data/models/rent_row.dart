import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/models/tenant.dart';

class RentRow {
  const RentRow({
    required this.tenant,
    required this.bed,
    required this.room,
    required this.amount,
    required this.status,
    this.method,
  });

  final Tenant tenant;
  final Bed bed;
  final Room room;
  final int amount;
  final RentCollectionStatus status;
  final String? method;
}
