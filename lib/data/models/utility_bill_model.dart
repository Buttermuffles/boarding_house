import 'package:equatable/equatable.dart';

class UtilityBillModel extends Equatable {
  final String id;
  final String tenantId;
  final String landlordId;
  final String? roomId;
  final String billingMonth;
  final String utilityType; // 'electricity' | 'water'
  final double previousReading;
  final double currentReading;
  final double consumption;
  final DateTime readingDate;
  final String? readingPhotoUrl;
  final double baseAmount;
  final double surcharges;
  final double fixedCharge;
  final double markupAmount;
  final double totalAmount;
  final Map<String, dynamic> rateSnapshot;
  final String? paymentId;
  final String status; // 'Unpaid' | 'Included' | 'Paid' | 'Waived'
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined fields (from utility_bill_history view)
  final String? tenantName;
  final String? roomNumber;
  final String? paymentStatus;

  const UtilityBillModel({
    required this.id,
    required this.tenantId,
    required this.landlordId,
    this.roomId,
    required this.billingMonth,
    required this.utilityType,
    required this.previousReading,
    required this.currentReading,
    required this.consumption,
    required this.readingDate,
    this.readingPhotoUrl,
    required this.baseAmount,
    required this.surcharges,
    required this.fixedCharge,
    required this.markupAmount,
    required this.totalAmount,
    required this.rateSnapshot,
    this.paymentId,
    required this.status,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.tenantName,
    this.roomNumber,
    this.paymentStatus,
  });

  bool get isElectricity => utilityType == 'electricity';
  bool get isWater => utilityType == 'water';
  String get unit => isElectricity ? 'kWh' : 'm³';

  factory UtilityBillModel.fromJson(Map<String, dynamic> json) =>
      UtilityBillModel(
        id: json['id'] as String,
        tenantId: json['tenant_id'] as String,
        landlordId: json['landlord_id'] as String,
        roomId: json['room_id'] as String?,
        billingMonth: json['billing_month'] as String,
        utilityType: json['utility_type'] as String,
        previousReading: (json['previous_reading'] as num).toDouble(),
        currentReading: (json['current_reading'] as num).toDouble(),
        consumption: (json['consumption'] as num).toDouble(),
        readingDate: _parseDate(json['reading_date']),
        readingPhotoUrl: json['reading_photo_url'] as String?,
        baseAmount: (json['base_amount'] as num).toDouble(),
        surcharges: (json['surcharges'] as num).toDouble(),
        fixedCharge: (json['fixed_charge'] as num).toDouble(),
        markupAmount: (json['markup_amount'] as num).toDouble(),
        totalAmount: (json['total_amount'] as num).toDouble(),
        rateSnapshot:
            json['rate_snapshot'] as Map<String, dynamic>? ?? {},
        paymentId: json['payment_id'] as String?,
        status: json['status'] as String,
        notes: json['notes'] as String?,
        createdAt: _parseDate(json['created_at']),
        updatedAt: _parseDate(json['updated_at']),
        tenantName: json['tenant_name'] as String?,
        roomNumber: json['room_number'] as String?,
        paymentStatus: json['payment_status'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'tenant_id': tenantId,
        'landlord_id': landlordId,
        'room_id': roomId,
        'billing_month': billingMonth,
        'utility_type': utilityType,
        'previous_reading': previousReading,
        'current_reading': currentReading,
        'reading_date': readingDate.toIso8601String().split('T').first,
        'reading_photo_url': readingPhotoUrl,
        'base_amount': 0,
        'surcharges': 0,
        'fixed_charge': 0,
        'markup_amount': 0,
        'notes': notes,
      };

  @override
  List<Object?> get props =>
      [id, tenantId, billingMonth, utilityType, totalAmount, status];

  static DateTime _parseDate(dynamic v) {
    if (v is DateTime) return v;
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }
}
