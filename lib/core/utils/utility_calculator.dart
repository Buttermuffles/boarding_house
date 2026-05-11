/// Pure Dart utility bill calculator — no API calls, instant results.
class UtilityBillCalculator {
  // ---------------------------------------------------------------------------
  // Electricity (Meralco-based)
  // ---------------------------------------------------------------------------
  static ElectricBillResult calculateElectricity({
    required double previousReading,
    required double currentReading,
    required double generationRate,
    required double distributionRate,
    required double taxesRate,
    required double fixedCharge,
    double markupPct = 0,
  }) {
    assert(currentReading >= previousReading,
        'Current reading must be ≥ previous reading');

    final consumption = currentReading - previousReading;
    final generation = consumption * generationRate;
    final distribution = consumption * distributionRate;
    final taxes = consumption * taxesRate;
    final subtotal = generation + distribution + taxes + fixedCharge;
    final markup = subtotal * (markupPct / 100);
    final total = subtotal + markup;

    return ElectricBillResult(
      consumptionKwh: consumption,
      generationCharge: _round(generation),
      distributionCharge: _round(distribution),
      taxesAndFees: _round(taxes),
      fixedCharge: _round(fixedCharge),
      markupAmount: _round(markup),
      totalAmount: _round(total),
    );
  }

  // ---------------------------------------------------------------------------
  // Water (Maynilad / Manila Water / Custom)
  // ---------------------------------------------------------------------------
  static WaterBillResult calculateWater({
    required double previousReading,
    required double currentReading,
    required double baseRate,
    required double envFeeRate,
    required double sewerRate,
    required double minimumCharge,
    double markupPct = 0,
  }) {
    assert(currentReading >= previousReading,
        'Current reading must be ≥ previous reading');

    final consumption = currentReading - previousReading;
    final waterCharge = consumption * baseRate;
    final envFee = consumption * envFeeRate;
    final sewer = consumption * sewerRate;
    final subtotal = waterCharge + envFee + sewer + minimumCharge;
    final markup = subtotal * (markupPct / 100);
    final total = subtotal + markup;

    return WaterBillResult(
      consumptionCubicMeters: consumption,
      waterCharge: _round(waterCharge),
      environmentalFee: _round(envFee),
      sewerCharge: _round(sewer),
      minimumCharge: _round(minimumCharge),
      markupAmount: _round(markup),
      totalAmount: _round(total),
    );
  }

  static double _round(double v) => (v * 100).roundToDouble() / 100;
}

class ElectricBillResult {
  final double consumptionKwh;
  final double generationCharge;
  final double distributionCharge;
  final double taxesAndFees;
  final double fixedCharge;
  final double markupAmount;
  final double totalAmount;

  const ElectricBillResult({
    required this.consumptionKwh,
    required this.generationCharge,
    required this.distributionCharge,
    required this.taxesAndFees,
    required this.fixedCharge,
    required this.markupAmount,
    required this.totalAmount,
  });
}

class WaterBillResult {
  final double consumptionCubicMeters;
  final double waterCharge;
  final double environmentalFee;
  final double sewerCharge;
  final double minimumCharge;
  final double markupAmount;
  final double totalAmount;

  const WaterBillResult({
    required this.consumptionCubicMeters,
    required this.waterCharge,
    required this.environmentalFee,
    required this.sewerCharge,
    required this.minimumCharge,
    required this.markupAmount,
    required this.totalAmount,
  });
}
