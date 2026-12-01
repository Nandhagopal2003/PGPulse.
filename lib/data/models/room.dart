import 'package:pgpulse/data/models/enums.dart';

class Room {
  const Room({
    required this.id,
    required this.pgId,
    required this.floor,
    required this.number,
    required this.sharing,
    this.ac = false,
  });

  final String id;
  final String pgId;
  final int floor;
  final String number;
  final SharingType sharing;
  final bool ac;
}
