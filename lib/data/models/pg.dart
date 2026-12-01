import 'package:pgpulse/data/models/enums.dart';

class Pg {
  const Pg({
    required this.id,
    required this.name,
    required this.area,
    required this.address,
    required this.ownerName,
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
  });

  final String id;
  final String name;
  final String area;
  final String address;
  final String ownerName;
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

  Pg copyWith({int? bedsAvailable, int? totalBeds}) {
    return Pg(
      id: id,
      name: name,
      area: area,
      address: address,
      ownerName: ownerName,
      floors: floors,
      totalBeds: totalBeds ?? this.totalBeds,
      bedsAvailable: bedsAvailable ?? this.bedsAvailable,
      priceFrom: priceFrom,
      sharing: sharing,
      ac: ac,
      food: food,
      gender: gender,
      distanceLabel: distanceLabel,
      rating: rating,
      reviewCount: reviewCount,
      amenities: amenities,
    );
  }
}
