import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/payment_model.dart';
import '../services/supabase_service.dart';
import '../services/app_cache.dart';
import '../../core/constants/supabase_constants.dart';
import '../../core/constants/utility_constants.dart';

class PaymentRepository {
  final _svc = SupabaseService.instance;
  final _mem = AppCache.instance;

  String _landlordDashboardKey(String landlordId) =>
      'cached_landlord_dashboard_$landlordId';
  String _tenantSummaryKey(String tenantId) =>
      'cached_tenant_summary_$tenantId';

  Future<List<PaymentModel>> getPayments({
    required String landlordId,
    String? tenantId,
    String? billingMonth,
    String? statusFilter,
    int page = 0,
  }) async {
    var query = _svc.client
        .from(SupabaseConstants.payments)
        .select()
        .eq('landlord_id', landlordId);
    if (tenantId != null) query = query.eq('tenant_id', tenantId);
    if (billingMonth != null) query = query.eq('billing_month', billingMonth);
    if (statusFilter != null) query = query.eq('status', statusFilter);

    final data = await query
        .order('due_date', ascending: false)
        .range(
          page * UtilityConstants.pageSize,
          (page + 1) * UtilityConstants.pageSize - 1,
        );

    return data.map((e) => PaymentModel.fromJson(e)).toList();
  }

  Future<List<PaymentModel>> getTenantPayments({
    required String tenantId,
    String? billingMonth,
    int page = 0,
  }) async {
    final query = _svc.client
        .from(SupabaseConstants.payments)
        .select();
    final data = await query
        .eq('tenant_id', tenantId)
        .order('due_date', ascending: false)
        .range(
          page * UtilityConstants.pageSize,
          (page + 1) * UtilityConstants.pageSize - 1,
        );

    if (billingMonth != null) query.eq('billing_month', billingMonth);

    return data.map((e) => PaymentModel.fromJson(e)).toList();
  }

  Future<PaymentModel> createPayment(PaymentModel payment) async {
    final data = await _svc.client
        .from(SupabaseConstants.payments)
        .insert(payment.toJson())
        .select()
        .single();
    return PaymentModel.fromJson(data);
  }

  Future<PaymentModel> updatePayment(PaymentModel payment) async {
    final data = await _svc.client
        .from(SupabaseConstants.payments)
        .update(payment.toJson())
        .eq('id', payment.id)
        .select()
        .single();
    return PaymentModel.fromJson(data);
  }

  Future<PaymentModel> markAsPaid({
    required String paymentId,
    required double amountPaid,
    required String paymentMethod,
    String? referenceNo,
    String? notes,
  }) async {
    final data = await _svc.client
        .from(SupabaseConstants.payments)
        .update({
          'amount_paid': amountPaid,
          'payment_method': paymentMethod,
          'reference_no': referenceNo,
          'status': 'Paid',
          'paid_date': DateTime.now().toIso8601String().split('T').first,
          'notes': notes,
        })
        .eq('id', paymentId)
        .select()
        .single();
    return PaymentModel.fromJson(data);
  }

  Future<void> deletePayment(String paymentId) async {
    await _svc.client
        .from(SupabaseConstants.payments)
        .delete()
        .eq('id', paymentId);
  }

  Stream<List<PaymentModel>> watchPayments({
    required String landlordId,
    String? tenantId,
    String? billingMonth,
    String? statusFilter,
  }) {
    return _svc.client
        .from(SupabaseConstants.payments)
        .stream(primaryKey: ['id'])
        .execute()
        .map((data) {
      var payments = (data as List).cast<Map<String, dynamic>>();
      // Filter by landlord_id
      payments = payments.where((p) => p['landlord_id'] == landlordId).toList();
      // Filter by tenant_id if provided
      if (tenantId != null) {
        payments = payments.where((p) => p['tenant_id'] == tenantId).toList();
      }
      // Filter by billing_month if provided
      if (billingMonth != null) {
        payments = payments.where((p) => p['billing_month'] == billingMonth).toList();
      }
      // Filter by status if provided
      if (statusFilter != null) {
        payments = payments.where((p) => p['status'] == statusFilter).toList();
      }
      // Sort by due_date descending
      payments.sort((a, b) => (b['due_date'] as String? ?? '').compareTo(a['due_date'] as String? ?? ''));
      return payments.map(PaymentModel.fromJson).toList();
    });
  }

  Stream<List<PaymentModel>> watchTenantPayments({
    required String tenantId,
    String? billingMonth,
  }) {
    return _svc.client
        .from(SupabaseConstants.payments)
        .stream(primaryKey: ['id'])
        .execute()
        .map((data) {
      var payments = (data as List).cast<Map<String, dynamic>>();
      // Filter by tenant_id
      payments = payments.where((p) => p['tenant_id'] == tenantId).toList();
      // Filter by billing_month if provided
      if (billingMonth != null) {
        payments = payments.where((p) => p['billing_month'] == billingMonth).toList();
      }
      // Sort by due_date descending
      payments.sort((a, b) => (b['due_date'] as String? ?? '').compareTo(a['due_date'] as String? ?? ''));
      return payments.map(PaymentModel.fromJson).toList();
    });
  }

  Future<Map<String, dynamic>?> getLandlordDashboard(
      String landlordId) async {
    return _mem.getOrFetch(
      key: 'landlord_dashboard_$landlordId',
      ttl: const Duration(minutes: 2),
      fetch: () async {
        final data = await _svc.client
            .from(SupabaseConstants.landlordDashboardSummary)
            .select()
            .eq('landlord_id', landlordId)
            .maybeSingle();
        if (data != null) {
          await _cacheMap(_landlordDashboardKey(landlordId), data);
        }
        return data;
      },
    );
  }

  Future<Map<String, dynamic>?> getTenantBillingSummary(
      String tenantId) async {
    return _mem.getOrFetch(
      key: 'tenant_summary_$tenantId',
      ttl: const Duration(minutes: 2),
      fetch: () async {
        final data = await _svc.client
            .from(SupabaseConstants.tenantBillingSummary)
            .select()
            .eq('tenant_id', tenantId)
            .maybeSingle();
        if (data != null) {
          await _cacheMap(_tenantSummaryKey(tenantId), data);
        }
        return data;
      },
    );
  }

  Future<Map<String, dynamic>?> getCachedLandlordDashboard(
      String landlordId) async {
    return _getCachedMap(_landlordDashboardKey(landlordId));
  }

  Future<Map<String, dynamic>?> getCachedTenantBillingSummary(
      String tenantId) async {
    return _getCachedMap(_tenantSummaryKey(tenantId));
  }

  Future<void> _cacheMap(String key, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(data));
  }

  Future<Map<String, dynamic>?> _getCachedMap(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    return Map<String, dynamic>.from(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }
}
