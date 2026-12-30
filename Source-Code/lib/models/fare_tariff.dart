class FareTariff {
  const FareTariff({
    this.minimumFare = 30,
    this.includedKm = 1.5,
    this.perKm = 18,
    this.nightSurchargePercent = 20,
    this.nightChargeEnabled = true,
    this.nightStartMinuteOfDay = 22 * 60,
    this.nightEndMinuteOfDay = 5 * 60,
    this.waitingChargePerMinute = 0,
  });

  final double minimumFare;
  final double includedKm;
  final double perKm;
  final double nightSurchargePercent;
  final bool nightChargeEnabled;
  final int nightStartMinuteOfDay;
  final int nightEndMinuteOfDay;
  final double waitingChargePerMinute;

  bool isNightChargeTime(DateTime time) {
    final minuteOfDay = time.hour * 60 + time.minute;
    if (nightStartMinuteOfDay == nightEndMinuteOfDay) return true;
    if (nightStartMinuteOfDay < nightEndMinuteOfDay) {
      return minuteOfDay >= nightStartMinuteOfDay &&
          minuteOfDay < nightEndMinuteOfDay;
    }
    return minuteOfDay >= nightStartMinuteOfDay ||
        minuteOfDay < nightEndMinuteOfDay;
  }

  Map<String, Object> toJson() => {
    'minimumFare': minimumFare,
    'includedKm': includedKm,
    'perKm': perKm,
    'nightSurchargePercent': nightSurchargePercent,
    'nightChargeEnabled': nightChargeEnabled,
    'nightStartMinuteOfDay': nightStartMinuteOfDay,
    'nightEndMinuteOfDay': nightEndMinuteOfDay,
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

    int readTime(String key, int fallback) {
      final value = json[key];
      if (value == null) return fallback;
      if (value is int && value >= 0 && value < 24 * 60) return value;
      throw FormatException('Invalid tariff time for $key');
    }

    final nightChargeEnabled = json['nightChargeEnabled'];
    if (nightChargeEnabled != null && nightChargeEnabled is! bool) {
      throw const FormatException('Invalid night charge setting');
    }

    final tariff = FareTariff(
      minimumFare: readRate('minimumFare', 30),
      includedKm: readRate('includedKm', 1.5),
      perKm: readRate('perKm', 18),
      nightSurchargePercent: readRate('nightSurchargePercent', 20),
      nightChargeEnabled: nightChargeEnabled as bool? ?? true,
      nightStartMinuteOfDay: readTime('nightStartMinuteOfDay', 22 * 60),
      nightEndMinuteOfDay: readTime('nightEndMinuteOfDay', 5 * 60),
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
    bool? nightChargeEnabled,
    int? nightStartMinuteOfDay,
    int? nightEndMinuteOfDay,
    double? waitingChargePerMinute,
  }) {
    return FareTariff(
      minimumFare: minimumFare ?? this.minimumFare,
      includedKm: includedKm ?? this.includedKm,
      perKm: perKm ?? this.perKm,
      nightSurchargePercent:
          nightSurchargePercent ?? this.nightSurchargePercent,
      nightChargeEnabled: nightChargeEnabled ?? this.nightChargeEnabled,
      nightStartMinuteOfDay:
          nightStartMinuteOfDay ?? this.nightStartMinuteOfDay,
      nightEndMinuteOfDay: nightEndMinuteOfDay ?? this.nightEndMinuteOfDay,
      waitingChargePerMinute:
          waitingChargePerMinute ?? this.waitingChargePerMinute,
    );
  }
}
