class EbSplit {
  const EbSplit({
    required this.units,
    required this.total,
    required this.shares,
  });

  final int units;
  final int total;
  final List<int> shares;
}

EbSplit? calculateEbSplit({
  required int previous,
  required int current,
  required double rate,
  required int roommates,
}) {
  if (roommates <= 0 || current <= previous || rate <= 0) {
    return null;
  }
  final units = current - previous;
  final total = (units * rate).round();
  if (total <= 0) {
    return null;
  }
  final base = total ~/ roommates;
  final extra = total % roommates;
  return EbSplit(
    units: units,
    total: total,
    shares: [for (var i = 0; i < roommates; i++) base + (i < extra ? 1 : 0)],
  );
}
