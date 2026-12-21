import 'package:pgpulse/data/models/enums.dart';

class Pg {
  const Pg({
    required this.id,
    required this.name,
    required this.area,
    required this.address,
    required this.ownerName,
    this.ownerId = '9000000001',
    this.ownerPhone,
    required this.floors,
    required this.totalBeds,
    required this.bedsAvailable,
    required this.priceFrom,
    required this.sharing,
    required this.ac,
    required this.food,
    required this.gender,
    required this.distanceLabel,
    required this.rating,
    required this.reviewCount,
    required this.amenities,
    this.occupiedBeds,
  });

  final String id;
  final String name;
  final String area;
  final String address;
  final String ownerName;
  final String ownerId;
  final String? ownerPhone;
  final int floors;
  final int totalBeds;
  final int bedsAvailable;
  final int priceFrom;
  final List<SharingType> sharing;
  final bool ac;
  final bool food;
  final PgGender gender;
  final String distanceLabel;
  final double rating;
  final int reviewCount;
  final List<String> amenities;
  final int? occupiedBeds;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'area': area,
    'address': address,
    'ownerName': ownerName,
    'ownerId': ownerId,
    'ownerPhone': ownerPhone,
    'floors': floors,
    'totalBeds': totalBeds,
    'bedsAvailable': bedsAvailable,
    'priceFrom': priceFrom,
    'sharing': sharing.map((value) => value.name).toList(),
    'ac': ac,
    'food': food,
    'gender': gender.name,
    'distanceLabel': distanceLabel,
    'rating': rating,
    'reviewCount': reviewCount,
    'amenities': amenities,
    'occupiedBeds': occupiedBeds,
  };

  factory Pg.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value! as Map);
    return Pg(
      id: json['id'] as String,
      name: json['name'] as String,
      area: json['area'] as String,
      address: json['address'] as String,
      ownerName: json['ownerName'] as String,
      ownerId: json['ownerId'] as String? ?? '9000000001',
      ownerPhone: json['ownerPhone'] as String?,
      floors: json['floors'] as int,
      totalBeds: json['totalBeds'] as int,
      bedsAvailable: json['bedsAvailable'] as int,
      priceFrom: json['priceFrom'] as int,
      sharing: (json['sharing'] as List)
          .map((value) => SharingType.values.byName(value as String))
          .toList(),
      ac: json['ac'] as bool,
      food: json['food'] as bool,
      gender: PgGender.values.byName(json['gender'] as String),
      distanceLabel: json['distanceLabel'] as String,
      rating: (json['rating'] as num).toDouble(),
      reviewCount: json['reviewCount'] as int,
      amenities: (json['amenities'] as List).cast<String>(),
      occupiedBeds: json['occupiedBeds'] as int?,
    );
  }

  Pg copyWith({
    String? id,
    String? name,
    String? area,
    String? address,
    String? ownerName,
    String? ownerId,
    String? ownerPhone,
    int? floors,
    int? bedsAvailable,
    int? totalBeds,
    int? priceFrom,
    List<SharingType>? sharing,
    bool? ac,
    bool? food,
    PgGender? gender,
    String? distanceLabel,
    double? rating,
    int? reviewCount,
    List<String>? amenities,
    int? occupiedBeds,
  }) {
    return Pg(
      id: id ?? this.id,
      name: name ?? this.name,
      area: area ?? this.area,
      address: address ?? this.address,
      ownerName: ownerName ?? this.ownerName,
      ownerId: ownerId ?? this.ownerId,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      floors: floors ?? this.floors,
      totalBeds: totalBeds ?? this.totalBeds,
      bedsAvailable: bedsAvailable ?? this.bedsAvailable,
      priceFrom: priceFrom ?? this.priceFrom,
      sharing: sharing ?? this.sharing,
      ac: ac ?? this.ac,
      food: food ?? this.food,
      gender: gender ?? this.gender,
      distanceLabel: distanceLabel ?? this.distanceLabel,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      amenities: amenities ?? this.amenities,
      occupiedBeds: occupiedBeds ?? this.occupiedBeds,
    );
  }
}
