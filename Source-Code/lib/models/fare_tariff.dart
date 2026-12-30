class FareTariff {
  const FareTariff({
    this.minimumFare = 30,
    this.includedKm = 1.5,
    this.perKm = 18,
    this.nightSurchargePercent = 20,
    this.waitingChargePerMinute = 0,
  });

  final double minimumFare;
  final double includedKm;
  final double perKm;
  final double nightSurchargePercent;
  final double waitingChargePerMinute;

  FareTariff copyWith({
    double? minimumFare,
    double? includedKm,
    double? perKm,
    double? nightSurchargePercent,
    double? waitingChargePerMinute,
  }) {
    return FareTariff(
      minimumFare: minimumFare ?? this.minimumFare,
      includedKm: includedKm ?? this.includedKm,
      perKm: perKm ?? this.perKm,
      nightSurchargePercent:
          nightSurchargePercent ?? this.nightSurchargePercent,
      waitingChargePerMinute:
          waitingChargePerMinute ?? this.waitingChargePerMinute,
    );
  }
}
