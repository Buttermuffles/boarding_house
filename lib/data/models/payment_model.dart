import 'package:equatable/equatable.dart';

class PaymentModel extends Equatable {
  final String id;
  final String tenantId;
  final String landlordId;
  final String paymentType;
  final double amount;
  final double amountPaid;
  final DateTime dueDate;
  final DateTime? paidDate;
  final String billingMonth;
  final double rentAmount;
  final double electricAmount;
  final double waterAmount;
  final String? paymentMethod;
  final String? referenceNo;
  final String status;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PaymentModel({
    required this.id,
    required this.tenantId,
    required this.landlordId,
    required this.paymentType,
    required this.amount,
    required this.amountPaid,
    required this.dueDate,
    this.paidDate,
    required this.billingMonth,
    required this.rentAmount,
    required this.electricAmount,
    required this.waterAmount,
    this.paymentMethod,
    this.referenceNo,
    required this.status,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  double get balance => amount - amountPaid;
  bool get isPaid => status == 'Paid';
  bool get isOverdue => status == 'Overdue';
  bool get isPending => status == 'Pending';

  factory PaymentModel.fromJson(Map<String, dynamic> json) => PaymentModel(
        id: json['id'] as String,
        tenantId: json['tenant_id'] as String,
        landlordId: json['landlord_id'] as String,
        paymentType: json['payment_type'] as String,
        amount: (json['amount'] as num).toDouble(),
        amountPaid: (json['amount_paid'] as num?)?.toDouble() ?? 0,
        dueDate: _parseDate(json['due_date']),
        paidDate: json['paid_date'] != null
            ? _parseDate(json['paid_date'])
            : null,
        billingMonth: json['billing_month'] as String,
        rentAmount: (json['rent_amount'] as num?)?.toDouble() ?? 0,
        electricAmount: (json['electric_amount'] as num?)?.toDouble() ?? 0,
        waterAmount: (json['water_amount'] as num?)?.toDouble() ?? 0,
        paymentMethod: json['payment_method'] as String?,
        referenceNo: json['reference_no'] as String?,
        status: json['status'] as String,
        notes: json['notes'] as String?,
        createdAt: _parseDate(json['created_at']),
        updatedAt: _parseDate(json['updated_at']),
      );

  Map<String, dynamic> toJson() => {
        'tenant_id': tenantId,
        'landlord_id': landlordId,
        'payment_type': paymentType,
        'amount': amount,
        'amount_paid': amountPaid,
        'due_date': dueDate.toIso8601String().split('T').first,
        'paid_date': paidDate?.toIso8601String().split('T').first,
        'billing_month': billingMonth,
        'rent_amount': rentAmount,
        'electric_amount': electricAmount,
        'water_amount': waterAmount,
        'payment_method': paymentMethod,
        'reference_no': referenceNo,
        'status': status,
        'notes': notes,
      };

  @override
  List<Object?> get props =>
      [id, tenantId, amount, status, billingMonth, dueDate];

  static DateTime _parseDate(dynamic v) {
    if (v is DateTime) return v;
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }
}
