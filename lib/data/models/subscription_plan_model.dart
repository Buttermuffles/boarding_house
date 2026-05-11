import 'package:equatable/equatable.dart';

class SubscriptionPlanModel extends Equatable {
  final String id;
  final String name;
  final String slug; // 'basic' | 'pro' | 'enterprise'
  final double priceMonthly;
  final int? maxRooms;
  final int? maxTenants;
  final Map<String, dynamic> features;
  final bool isActive;
  final DateTime createdAt;

  const SubscriptionPlanModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.priceMonthly,
    this.maxRooms,
    this.maxTenants,
    required this.features,
    required this.isActive,
    required this.createdAt,
  });

  bool get isFree => priceMonthly == 0;
  bool get hasUtilityBilling => features['utility_billing'] == true;
  bool get hasReports => features['reports'] == true;
  bool get hasPdfSoa => features['pdf_soa'] == true;
  bool get hasMultiProperty => features['multi_property'] == true;
  bool get isUnlimited => maxRooms == null;

  bool hasFeature(String key) => features[key] == true;

  factory SubscriptionPlanModel.fromJson(Map<String, dynamic> json) =>
      SubscriptionPlanModel(
        id: json['id'] as String,
        name: json['name'] as String,
        slug: json['slug'] as String,
        priceMonthly: (json['price_monthly'] as num).toDouble(),
        maxRooms: json['max_rooms'] as int?,
        maxTenants: json['max_tenants'] as int?,
        features: json['features'] as Map<String, dynamic>? ?? {},
        isActive: json['is_active'] as bool? ?? true,
        createdAt: _parseDate(json['created_at']),
      );

  static DateTime _parseDate(dynamic v) {
    if (v is DateTime) return v;
    if (v is String && v.isNotEmpty) {
      return DateTime.tryParse(v) ?? DateTime.now();
    }
    return DateTime.now();
  }

  @override
  List<Object?> get props => [id, slug, priceMonthly];
}

class LandlordSubscriptionModel extends Equatable {
  final String id;
  final String landlordId;
  final String planId;
  final String status;
  final String billingCycle;
  final DateTime currentPeriodStart;
  final DateTime currentPeriodEnd;
  final DateTime? trialEnd;
  final String? paymongoSubscriptionId;
  final DateTime? cancelledAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined
  final SubscriptionPlanModel? plan;

  const LandlordSubscriptionModel({
    required this.id,
    required this.landlordId,
    required this.planId,
    required this.status,
    required this.billingCycle,
    required this.currentPeriodStart,
    required this.currentPeriodEnd,
    this.trialEnd,
    this.paymongoSubscriptionId,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
    this.plan,
  });

  bool get isActive => status == 'active';
  bool get isCancelled => status == 'cancelled';
  String get planSlug => plan?.slug ?? 'basic';
  bool hasFeature(String key) => plan?.hasFeature(key) ?? false;

  factory LandlordSubscriptionModel.fromJson(Map<String, dynamic> json) =>
      LandlordSubscriptionModel(
        id: json['id'] as String,
        landlordId: json['landlord_id'] as String,
        planId: json['plan_id'] as String,
        status: json['status'] as String,
        billingCycle: json['billing_cycle'] as String,
        currentPeriodStart: _parseDate(json['current_period_start']),
        currentPeriodEnd: _parseDate(json['current_period_end']),
        trialEnd: json['trial_end'] != null
            ? _parseDate(json['trial_end'])
            : null,
        paymongoSubscriptionId:
            json['paymongo_subscription_id'] as String?,
        cancelledAt: json['cancelled_at'] != null
            ? _parseDate(json['cancelled_at'])
            : null,
        createdAt: _parseDate(json['created_at']),
        updatedAt: _parseDate(json['updated_at']),
        plan: json['subscription_plans'] != null
            ? SubscriptionPlanModel.fromJson(
                json['subscription_plans'] as Map<String, dynamic>)
            : null,
      );

  @override
  List<Object?> get props => [id, landlordId, planId, status];

  static DateTime _parseDate(dynamic v) {
    if (v is DateTime) return v;
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }
}
