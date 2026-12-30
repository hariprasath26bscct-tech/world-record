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

  Map<String, double> toJson() => {
    'minimumFare': minimumFare,
    'includedKm': includedKm,
    'perKm': perKm,
    'nightSurchargePercent': nightSurchargePercent,
    'waitingChargePerMinute': waitingChargePerMinute,
  };

  factory FareTariff.fromJson(Map<String, dynamic> json) {
    double readRate(String key, double fallback) {
      final value = json[key];
      if (value == null) return fallback;
      if (value is num && value.isFinite && value >= 0) {
        return value.toDouble();
      }
      throw FormatException('Invalid tariff value for $key');
    }

    final tariff = FareTariff(
      minimumFare: readRate('minimumFare', 30),
      includedKm: readRate('includedKm', 1.5),
      perKm: readRate('perKm', 18),
      nightSurchargePercent: readRate('nightSurchargePercent', 20),
      waitingChargePerMinute: readRate('waitingChargePerMinute', 0),
    );
    if (tariff.nightSurchargePercent > 100) {
      throw const FormatException('Night surcharge cannot exceed 100%');
    }
    return tariff;
  }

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
