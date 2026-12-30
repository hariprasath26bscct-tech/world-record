class FareCheck {
  const FareCheck({
    required this.distanceKm,
    required this.quotedFare,
    required this.baseFare,
    required this.distanceFare,
    required this.nightCharge,
    required this.waitingCharge,
    required this.estimatedFare,
    required this.waitingMinutes,
    required this.isNightRide,
    required this.checkedAt,
    this.passengerCount = 1,
  });

  final double distanceKm;
  final double quotedFare;
  final double baseFare;
  final double distanceFare;
  final double nightCharge;
  final double waitingCharge;
  final double estimatedFare;
  final double waitingMinutes;
  final bool isNightRide;
  final DateTime checkedAt;
  final int passengerCount;

  double get estimatedFarePerPerson => estimatedFare / passengerCount;
  double get quotedFarePerPerson => quotedFare / passengerCount;
  double get fairMinimum => estimatedFare * 0.9;
  double get fairMaximum => estimatedFare * 1.1;
  double get priceDifference => quotedFare - estimatedFare;
  double? get priceDifferencePercent =>
      estimatedFare == 0 ? null : priceDifference / estimatedFare * 100;

  String get verdict {
    if (quotedFare > estimatedFare * 1.2) return 'Overcharged';
    if (quotedFare > fairMaximum) return 'Slightly high';
    return 'Fair';
  }
}
