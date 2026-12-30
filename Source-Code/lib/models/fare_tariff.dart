class FareTariff {
  const FareTariff({
    this.baseFare = 30,
    this.includedKm = 1.5,
    this.perKm = 18,
    this.nightSurchargePercent = 20,
  });

  final double baseFare;
  final double includedKm;
  final double perKm;
  final double nightSurchargePercent;

  FareTariff copyWith({
    double? baseFare,
    double? includedKm,
    double? perKm,
    double? nightSurchargePercent,
  }) {
    return FareTariff(
      baseFare: baseFare ?? this.baseFare,
      includedKm: includedKm ?? this.includedKm,
      perKm: perKm ?? this.perKm,
      nightSurchargePercent:
          nightSurchargePercent ?? this.nightSurchargePercent,
    );
  }
}
