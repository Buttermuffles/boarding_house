import 'package:equatable/equatable.dart';

class UtilityRateConfigModel extends Equatable {
  final String id;
  final String landlordId;
  // Electricity
  final double elecGenerationRate;
  final double elecDistributionRate;
  final double elecTaxesRate;
  final double elecFixedCharge;
  final double elecMarkupPct;
  // Water
  final String waterUtility; // 'Maynilad' | 'Manila Water' | 'Custom'
  final double waterBaseRate;
  final double waterEnvFee;
  final double waterSewerCharge;
  final double waterMinimumCharge;
  final double waterMarkupPct;
  final DateTime updatedAt;

  const UtilityRateConfigModel({
    required this.id,
    required this.landlordId,
    required this.elecGenerationRate,
    required this.elecDistributionRate,
    required this.elecTaxesRate,
    required this.elecFixedCharge,
    required this.elecMarkupPct,
    required this.waterUtility,
    required this.waterBaseRate,
    required this.waterEnvFee,
    required this.waterSewerCharge,
    required this.waterMinimumCharge,
    required this.waterMarkupPct,
    required this.updatedAt,
  });

  double get totalElecRatePerKwh =>
      elecGenerationRate + elecDistributionRate + elecTaxesRate;

  factory UtilityRateConfigModel.fromJson(Map<String, dynamic> json) =>
      UtilityRateConfigModel(
        id: json['id'] as String,
        landlordId: json['landlord_id'] as String,
        elecGenerationRate:
            (json['elec_generation_rate'] as num).toDouble(),
        elecDistributionRate:
            (json['elec_distribution_rate'] as num).toDouble(),
        elecTaxesRate: (json['elec_taxes_rate'] as num).toDouble(),
        elecFixedCharge: (json['elec_fixed_charge'] as num).toDouble(),
        elecMarkupPct: (json['elec_markup_pct'] as num).toDouble(),
        waterUtility: json['water_utility'] as String,
        waterBaseRate: (json['water_base_rate'] as num).toDouble(),
        waterEnvFee: (json['water_env_fee'] as num).toDouble(),
        waterSewerCharge: (json['water_sewer_charge'] as num).toDouble(),
        waterMinimumCharge:
            (json['water_minimum_charge'] as num).toDouble(),
        waterMarkupPct: (json['water_markup_pct'] as num).toDouble(),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'landlord_id': landlordId,
        'elec_generation_rate': elecGenerationRate,
        'elec_distribution_rate': elecDistributionRate,
        'elec_taxes_rate': elecTaxesRate,
        'elec_fixed_charge': elecFixedCharge,
        'elec_markup_pct': elecMarkupPct,
        'water_utility': waterUtility,
        'water_base_rate': waterBaseRate,
        'water_env_fee': waterEnvFee,
        'water_sewer_charge': waterSewerCharge,
        'water_minimum_charge': waterMinimumCharge,
        'water_markup_pct': waterMarkupPct,
      };

  @override
  List<Object?> get props => [id, landlordId, updatedAt];
}
