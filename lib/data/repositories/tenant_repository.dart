import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/tenant_model.dart';
import '../services/supabase_service.dart';
import '../../core/constants/supabase_constants.dart';
import '../../core/constants/utility_constants.dart';

class TenantRepository {
  final _svc = SupabaseService.instance;
  static const String _tenantSelect =
      '*, profiles!tenants_user_id_fkey(*), rooms(*)';

  Future<List<TenantModel>> getTenants({
    required String landlordId,
    bool activeOnly = true,
    String? search,
    int page = 0,
  }) async {
    var query = _svc.client.from(SupabaseConstants.tenants).select(_tenantSelect);

    if (activeOnly) {
      query = query.eq('is_active', true);
    }

    final data = await query
        .eq('landlord_id', landlordId)
        .order('created_at', ascending: false)
        .range(
          page * UtilityConstants.pageSize,
          (page + 1) * UtilityConstants.pageSize - 1,
        );

    var tenants = data.map((e) => TenantModel.fromJson(e)).toList();

    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      tenants = tenants
          .where((t) =>
              t.displayName.toLowerCase().contains(q) ||
              t.roomDisplay.toLowerCase().contains(q))
          .toList();
    }

    return tenants;
  }

  Stream<List<TenantModel>> watchTenants({
    required String landlordId,
    bool activeOnly = true,
    String? search,
  }) {
    return _svc.client
        .from(SupabaseConstants.tenants)
        .stream(primaryKey: ['id'])
        .execute()
        .map((data) {
      var tenants = (data as List).cast<Map<String, dynamic>>();
      // Filter by landlord_id
      tenants = tenants.where((t) => t['landlord_id'] == landlordId).toList();
      // Filter by is_active if needed
      if (activeOnly) {
        tenants = tenants.where((t) => t['is_active'] == true).toList();
      }
      // Sort by created_at descending
      tenants.sort((a, b) => (b['created_at'] as String? ?? '').compareTo(a['created_at'] as String? ?? ''));
      // Filter by search if provided
      if (search != null && search.isNotEmpty) {
        final q = search.toLowerCase();
        tenants = tenants
            .where((t) {
              final displayName = (t['profiles'] as Map?)?['full_name'] as String? ?? '';
              final roomDisplay = ((t['rooms'] as List?)?.isNotEmpty == true ? (t['rooms'][0] as Map?)?.toString() : '') ?? '';
              return displayName.toLowerCase().contains(q) || roomDisplay.toLowerCase().contains(q);
            })
            .toList();
      }
      return tenants.map(TenantModel.fromJson).toList();
    });
  }

  Future<TenantModel?> getTenantByUserId(String userId) async {
    final query = _svc.client
        .from(SupabaseConstants.tenants)
        .select(_tenantSelect);
    final data = await query.eq('user_id', userId).eq('is_active', true).maybeSingle();
    if (data == null) return null;
    return TenantModel.fromJson(data);
  }

  Future<TenantModel> getTenant(String tenantId) async {
    final data = await _svc.client
        .from(SupabaseConstants.tenants)
        .select(_tenantSelect)
        .eq('id', tenantId)
        .single();
    return TenantModel.fromJson(data);
  }

  Future<TenantModel> createTenant(TenantModel tenant) async {
    final data = await _svc.client
        .from(SupabaseConstants.tenants)
        .insert(tenant.toJson())
        .select(_tenantSelect)
        .single();
    return TenantModel.fromJson(data);
  }

  Future<TenantModel> updateTenant(TenantModel tenant) async {
    final data = await _svc.client
        .from(SupabaseConstants.tenants)
        .update(tenant.toJson())
        .eq('id', tenant.id)
        .select(_tenantSelect)
        .single();
    return TenantModel.fromJson(data);
  }

  Future<void> deactivateTenant(String tenantId) async {
    await _svc.client.from(SupabaseConstants.tenants).update({
      'is_active': false,
      'move_out_date': DateTime.now().toIso8601String().split('T').first,
    }).eq('id', tenantId);
  }

  Future<int> getActiveTenantCount(String landlordId) async {
    final res = await _svc.client
        .from(SupabaseConstants.tenants)
        .select()
        .eq('landlord_id', landlordId)
        .eq('is_active', true)
        .count(CountOption.exact);
    return res.count;
  }
}
