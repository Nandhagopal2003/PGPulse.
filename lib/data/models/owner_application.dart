enum OwnerApplicationStatus { pending, approved, rejected }

class OwnerApplication {
  const OwnerApplication({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.mobile,
    required this.email,
    required this.businessName,
    required this.address,
    required this.buildingCount,
    required this.verificationDetails,
    required this.photoPaths,
    required this.documentPaths,
    this.passwordSalt,
    this.passwordHash,
    required this.status,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewNote,
    this.history = const [],
  });

  final String id;
  final String ownerId;
  final String ownerName;
  final String mobile;
  final String email;
  final String businessName;
  final String address;
  final int buildingCount;
  final String verificationDetails;
  final List<String> photoPaths;
  final List<String> documentPaths;
  final String? passwordSalt;
  final String? passwordHash;
  final OwnerApplicationStatus status;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewNote;
  final List<OwnerApplicationHistory> history;

  Map<String, Object?> toJson() => {
    'id': id,
    'ownerId': ownerId,
    'ownerName': ownerName,
    'mobile': mobile,
    'email': email,
    'businessName': businessName,
    'address': address,
    'buildingCount': buildingCount,
    'verificationDetails': verificationDetails,
    'photoPaths': photoPaths,
    'documentPaths': documentPaths,
    'passwordSalt': passwordSalt,
    'passwordHash': passwordHash,
    'status': status.name,
    'submittedAt': submittedAt.toIso8601String(),
    'reviewedAt': reviewedAt?.toIso8601String(),
    'reviewNote': reviewNote,
    'history': history.map((item) => item.toJson()).toList(),
  };

  factory OwnerApplication.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return OwnerApplication(
      id: json['id'] as String,
      ownerId: json['ownerId'] as String,
      ownerName: json['ownerName'] as String,
      mobile: json['mobile'] as String,
      email: json['email'] as String,
      businessName: json['businessName'] as String,
      address: json['address'] as String,
      buildingCount: json['buildingCount'] as int,
      verificationDetails: json['verificationDetails'] as String,
      photoPaths: (json['photoPaths'] as List).cast<String>(),
      documentPaths: (json['documentPaths'] as List).cast<String>(),
      passwordSalt: json['passwordSalt'] as String?,
      passwordHash: json['passwordHash'] as String?,
      status: OwnerApplicationStatus.values.byName(json['status'] as String),
      submittedAt: DateTime.parse(json['submittedAt'] as String),
      reviewedAt: json['reviewedAt'] == null
          ? null
          : DateTime.parse(json['reviewedAt'] as String),
      reviewNote: json['reviewNote'] as String?,
      history: (json['history'] as List? ?? const [])
          .map((item) => OwnerApplicationHistory.fromJson(item))
          .toList(),
    );
  }

  OwnerApplication copyWith({
    OwnerApplicationStatus? status,
    DateTime? reviewedAt,
    String? reviewNote,
    bool clearReviewNote = false,
    List<OwnerApplicationHistory>? history,
  }) {
    return OwnerApplication(
      id: id,
      ownerId: ownerId,
      ownerName: ownerName,
      mobile: mobile,
      email: email,
      businessName: businessName,
      address: address,
      buildingCount: buildingCount,
      verificationDetails: verificationDetails,
      photoPaths: photoPaths,
      documentPaths: documentPaths,
      passwordSalt: passwordSalt,
      passwordHash: passwordHash,
      status: status ?? this.status,
      submittedAt: submittedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewNote: clearReviewNote ? null : reviewNote ?? this.reviewNote,
      history: history ?? this.history,
    );
  }
}

class OwnerApplicationHistory {
  const OwnerApplicationHistory({
    required this.status,
    required this.at,
    this.note,
  });

  final OwnerApplicationStatus status;
  final DateTime at;
  final String? note;

  Map<String, Object?> toJson() => {
    'status': status.name,
    'at': at.toIso8601String(),
    'note': note,
  };

  factory OwnerApplicationHistory.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return OwnerApplicationHistory(
      status: OwnerApplicationStatus.values.byName(json['status'] as String),
      at: DateTime.parse(json['at'] as String),
      note: json['note'] as String?,
    );
  }
}
