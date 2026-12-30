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

  Map<String, Object> toJson() => {
    'distanceKm': distanceKm,
    'quotedFare': quotedFare,
    'baseFare': baseFare,
    'distanceFare': distanceFare,
    'nightCharge': nightCharge,
    'waitingCharge': waitingCharge,
    'estimatedFare': estimatedFare,
    'waitingMinutes': waitingMinutes,
    'isNightRide': isNightRide,
    'checkedAt': checkedAt.toIso8601String(),
    'passengerCount': passengerCount,
  };

  factory FareCheck.fromJson(Map<String, dynamic> json) {
    double readNumber(String key) {
      final value = json[key];
      if (value is! num || !value.toDouble().isFinite) {
        throw FormatException('Saved trip record has an invalid $key value.');
      }
      return value.toDouble();
    }

    final checkedAtValue = json['checkedAt'];
    final checkedAt = checkedAtValue is String
        ? DateTime.tryParse(checkedAtValue)
        : null;
    if (checkedAt == null) {
      throw const FormatException('Saved trip record has an invalid date.');
    }
    final isNightRide = json['isNightRide'];
    if (isNightRide is! bool) {
      throw const FormatException(
        'Saved trip record has invalid night status.',
      );
    }
    final passengerCountValue = json['passengerCount'] ?? 1;
    if (passengerCountValue is! int ||
        passengerCountValue < 1 ||
        passengerCountValue > 3) {
      throw const FormatException(
        'Saved trip record has an invalid passenger count.',
      );
    }

    return FareCheck(
      distanceKm: readNumber('distanceKm'),
      quotedFare: readNumber('quotedFare'),
      baseFare: readNumber('baseFare'),
      distanceFare: readNumber('distanceFare'),
      nightCharge: readNumber('nightCharge'),
      waitingCharge: readNumber('waitingCharge'),
      estimatedFare: readNumber('estimatedFare'),
      waitingMinutes: readNumber('waitingMinutes'),
      isNightRide: isNightRide,
      checkedAt: checkedAt,
      passengerCount: passengerCountValue,
    );
  }

  String get verdict {
    if (quotedFare > estimatedFare * 1.2) return 'Overcharged';
    if (quotedFare > fairMaximum) return 'Slightly high';
    return 'Fair';
  }
}
