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
  final String emergencyName;
  final String emergencyPhone;
  final bool aadhaarUploaded;
  final bool left;

  Tenant copyWith({
    int? rent,
    int? ebShare,
    DateTime? checkOut,
    bool clearCheckOut = false,
    bool? left,
  }) {
    return Tenant(
      id: id,
      name: name,
      phone: phone,
      rent: rent ?? this.rent,
      ebShare: ebShare ?? this.ebShare,
      checkIn: checkIn,
      checkOut: clearCheckOut ? null : (checkOut ?? this.checkOut),
      bedId: bedId,
      pgId: pgId,
      emergencyName: emergencyName,
      emergencyPhone: emergencyPhone,
      aadhaarUploaded: aadhaarUploaded,
      left: left ?? this.left,
    );
  }
}
