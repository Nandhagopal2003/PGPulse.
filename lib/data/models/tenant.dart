class Tenant {
  const Tenant({
    required this.id,
    required this.name,
    required this.phone,
    required this.rent,
    required this.ebShare,
    required this.checkIn,
    required this.bedId,
    required this.pgId,
    this.roomNumber,
    this.bedCode,
    this.checkOut,
    this.emergencyName = 'Family contact',
    this.emergencyPhone = '9800000000',
    this.aadhaarUploaded = true,
    this.left = false,
  });

  final String id;
  final String name;
  final String phone;
  final int rent;
  final int ebShare;
  final DateTime checkIn;
  final DateTime? checkOut;
  final String bedId;
  final String pgId;
  final String? roomNumber;
  final String? bedCode;
  final String emergencyName;
  final String emergencyPhone;
  final bool aadhaarUploaded;
  final bool left;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'rent': rent,
    'ebShare': ebShare,
    'checkIn': checkIn.toIso8601String(),
    'checkOut': checkOut?.toIso8601String(),
    'bedId': bedId,
    'pgId': pgId,
    'roomNumber': roomNumber,
    'bedCode': bedCode,
    'emergencyName': emergencyName,
    'emergencyPhone': emergencyPhone,
    'aadhaarUploaded': aadhaarUploaded,
    'left': left,
  };

  factory Tenant.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return Tenant(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      rent: json['rent'] as int,
      ebShare: json['ebShare'] as int,
      checkIn: DateTime.parse(json['checkIn'] as String),
      checkOut: json['checkOut'] == null
          ? null
          : DateTime.parse(json['checkOut'] as String),
      bedId: json['bedId'] as String,
      pgId: json['pgId'] as String,
      roomNumber: json['roomNumber'] as String?,
      bedCode: json['bedCode'] as String?,
      emergencyName: json['emergencyName'] as String,
      emergencyPhone: json['emergencyPhone'] as String,
      aadhaarUploaded: json['aadhaarUploaded'] as bool,
      left: json['left'] as bool,
    );
  }

  Tenant copyWith({
    String? name,
    String? phone,
    int? rent,
    int? ebShare,
    DateTime? checkIn,
    DateTime? checkOut,
    bool clearCheckOut = false,
    String? emergencyName,
    String? emergencyPhone,
    String? roomNumber,
    String? bedCode,
    bool? aadhaarUploaded,
    bool? left,
  }) {
    return Tenant(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      rent: rent ?? this.rent,
      ebShare: ebShare ?? this.ebShare,
      checkIn: checkIn ?? this.checkIn,
      checkOut: clearCheckOut ? null : (checkOut ?? this.checkOut),
      bedId: bedId,
      pgId: pgId,
      roomNumber: roomNumber ?? this.roomNumber,
      bedCode: bedCode ?? this.bedCode,
      emergencyName: emergencyName ?? this.emergencyName,
      emergencyPhone: emergencyPhone ?? this.emergencyPhone,
      aadhaarUploaded: aadhaarUploaded ?? this.aadhaarUploaded,
      left: left ?? this.left,
    );
  }
}
