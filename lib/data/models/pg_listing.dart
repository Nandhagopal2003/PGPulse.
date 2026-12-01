import 'package:pgpulse/data/models/pg.dart';

enum PgListingStatus { pending, live, rejected }

class PgListing {
  const PgListing({
    required this.pg,
    required this.status,
    required this.hasTnebBill,
    required this.ownerIdVerified,
    this.rejectionReason,
  });

  final Pg pg;
  final PgListingStatus status;
  final bool hasTnebBill;
  final bool ownerIdVerified;
  final String? rejectionReason;

  PgListing copyWith({
    Pg? pg,
    PgListingStatus? status,
    String? rejectionReason,
    bool clearRejectionReason = false,
  }) {
    return PgListing(
      pg: pg ?? this.pg,
      status: status ?? this.status,
      hasTnebBill: hasTnebBill,
      ownerIdVerified: ownerIdVerified,
      rejectionReason: clearRejectionReason
          ? null
          : rejectionReason ?? this.rejectionReason,
    );
  }
}
