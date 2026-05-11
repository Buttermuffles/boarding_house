import '../models/utility_bill_model.dart';
import '../models/utility_rate_config_model.dart';
import '../services/supabase_service.dart';
import '../../core/constants/supabase_constants.dart';
import '../../core/constants/utility_constants.dart';

class UtilityBillRepository {
  final _svc = SupabaseService.instance;

  // ── Rate Config ─────────────────────────────────────────────────────────────

  Future<UtilityRateConfigModel?> getRateConfig(String landlordId) async {
    final data = await _svc.client
        .from(SupabaseConstants.utilityRateConfigs)
        .select()
        .eq('landlord_id', landlordId)
        .maybeSingle();
    if (data == null) return null;
    return UtilityRateConfigModel.fromJson(data);
  }

  Future<UtilityRateConfigModel> upsertRateConfig(
      UtilityRateConfigModel config) async {
    final data = await _svc.client
        .from(SupabaseConstants.utilityRateConfigs)
        .upsert(config.toJson(), onConflict: 'landlord_id')
        .select()
        .single();
    return UtilityRateConfigModel.fromJson(data);
  }

  // ── Utility Bills ────────────────────────────────────────────────────────────

  Future<List<UtilityBillModel>> getLandlordBills({
    required String landlordId,
    String? tenantId,
    String? billingMonth,
    String? utilityType,
    int page = 0,
  }) async {
    final query = _svc.client
        .from(SupabaseConstants.utilityBillHistory)
        .select();
    final data = await query
        .eq('landlord_id', landlordId)
        .order('billing_month', ascending: false)
        .order('created_at', ascending: false)
        .range(
          page * UtilityConstants.pageSize,
          (page + 1) * UtilityConstants.pageSize - 1,
        );

    if (tenantId != null) query.eq('tenant_id', tenantId);
    if (billingMonth != null) query.eq('billing_month', billingMonth);
    if (utilityType != null) query.eq('utility_type', utilityType);

    return data.map((e) => UtilityBillModel.fromJson(e)).toList();
  }

  Future<List<UtilityBillModel>> getTenantBills({
    required String tenantId,
    String? utilityType,
    int page = 0,
  }) async {
    final query = _svc.client
        .from(SupabaseConstants.utilityBills)
        .select();
    final data = await query
        .eq('tenant_id', tenantId)
        .order('billing_month', ascending: false)
        .range(
          page * UtilityConstants.pageSize,
          (page + 1) * UtilityConstants.pageSize - 1,
        );

    if (utilityType != null) query.eq('utility_type', utilityType);

    return data.map((e) => UtilityBillModel.fromJson(e)).toList();
  }

  Future<UtilityBillModel?> getLastReading({
    required String tenantId,
    required String utilityType,
  }) async {
    final query = _svc.client
        .from(SupabaseConstants.utilityBills)
        .select();
    final data = await query
        .eq('tenant_id', tenantId)
        .eq('utility_type', utilityType)
        .order('billing_month', ascending: false)
        .limit(1)
        .maybeSingle();
    if (data == null) return null;
    return UtilityBillModel.fromJson(data);
  }

  Future<UtilityBillModel> recordBill(UtilityBillModel bill) async {
    final data = await _svc.client
        .from(SupabaseConstants.utilityBills)
        .insert(bill.toJson())
        .select()
        .single();
    return UtilityBillModel.fromJson(data);
  }

  Future<void> updateBillStatus(String billId, String status,
      {String? paymentId}) async {
    await _svc.client.from(SupabaseConstants.utilityBills).update({
      'status': status,
      if (paymentId != null) 'payment_id': paymentId,
    }).eq('id', billId);
  }

  Future<void> deleteBill(String billId) async {
    await _svc.client
        .from(SupabaseConstants.utilityBills)
        .delete()
        .eq('id', billId);
  }
}
