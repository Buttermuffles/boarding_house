class UtilityConstants {
  UtilityConstants._();

  // Default Meralco electricity rates (₱/kWh)
  static const double defaultGenerationRate = 11.80;
  static const double defaultDistributionRate = 1.85;
  static const double defaultTaxesRate = 2.10;
  static const double defaultElecFixedCharge = 40.00;
  static const double defaultElecMarkupPct = 0.0;

  // Default Maynilad water rates (₱/m³)
  static const double maynilladBaseRate = 26.30;
  static const double manilaWaterBaseRate = 24.95;
  static const double defaultWaterEnvFee = 5.50;
  static const double defaultWaterSewerCharge = 3.20;
  static const double defaultWaterMinimumCharge = 180.00;
  static const double defaultWaterMarkupPct = 0.0;

  // Pagination
  static const int pageSize = 20;

  // Billing month format
  static const String billingMonthFormat = 'yyyy-MM';

  // Lifeline tier threshold (kWh)
  static const double lifelineTierMax = 100.0;
}
