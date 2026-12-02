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

  Map<String, Object?> toJson() => {
    'pg': pg.toJson(),
    'status': status.name,
    'hasTnebBill': hasTnebBill,
    'ownerIdVerified': ownerIdVerified,
    'rejectionReason': rejectionReason,
  };

  factory PgListing.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return PgListing(
      pg: Pg.fromJson(json['pg']),
      status: PgListingStatus.values.byName(json['status'] as String),
      hasTnebBill: json['hasTnebBill'] as bool,
      ownerIdVerified: json['ownerIdVerified'] as bool,
      rejectionReason: json['rejectionReason'] as String?,
    );
  }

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
