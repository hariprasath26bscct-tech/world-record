class FareCheck {
  const FareCheck({
    required this.distanceKm,
    required this.quotedFare,
    required this.estimatedFare,
    required this.waitingMinutes,
    required this.isNightRide,
    required this.checkedAt,
  });

  final double distanceKm;
  final double quotedFare;
  final double estimatedFare;
  final double waitingMinutes;
  final bool isNightRide;
  final DateTime checkedAt;

  double get fairMinimum => estimatedFare * 0.9;
  double get fairMaximum => estimatedFare * 1.1;

  String get verdict {
    if (quotedFare > fairMaximum * 1.2) return 'Much higher';
    if (quotedFare > fairMaximum) return 'A little high';
    if (quotedFare < fairMinimum * 0.8) return 'Below estimate';
    return 'Looks fair';
  }
}
