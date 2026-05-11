import '../models/maintenance_request_model.dart';
import '../services/supabase_service.dart';
import '../../core/constants/supabase_constants.dart';
import '../../core/constants/utility_constants.dart';

class RequestRepository {
  final _svc = SupabaseService.instance;

  Future<List<MaintenanceRequestModel>> getRequests({
    String? landlordId,
    String? tenantId,
    String? statusFilter,
    int page = 0,
  }) async {
    final query = _svc.client
        .from(SupabaseConstants.maintenanceRequests)
        .select();
    final data = await query
        .order('created_at', ascending: false)
        .range(
          page * UtilityConstants.pageSize,
          (page + 1) * UtilityConstants.pageSize - 1,
        );

    if (landlordId != null) query.eq('landlord_id', landlordId);
    if (tenantId != null) query.eq('tenant_id', tenantId);
    if (statusFilter != null) query.eq('status', statusFilter);

    return data.map((e) => MaintenanceRequestModel.fromJson(e)).toList();
  }

  Future<MaintenanceRequestModel> createRequest(
      MaintenanceRequestModel request) async {
    final data = await _svc.client
        .from(SupabaseConstants.maintenanceRequests)
        .insert(request.toJson())
        .select()
        .single();
    return MaintenanceRequestModel.fromJson(data);
  }

  Future<MaintenanceRequestModel> updateRequest(
      MaintenanceRequestModel request) async {
    final data = await _svc.client
        .from(SupabaseConstants.maintenanceRequests)
        .update(request.toJson())
        .eq('id', request.id)
        .select()
        .single();
    return MaintenanceRequestModel.fromJson(data);
  }

  Future<MaintenanceRequestModel> resolveRequest({
    required String requestId,
    required String remarks,
  }) async {
    final data = await _svc.client
        .from(SupabaseConstants.maintenanceRequests)
        .update({
          'status': 'Resolved',
          'remarks': remarks,
          'resolved_at': DateTime.now().toIso8601String(),
        })
        .eq('id', requestId)
        .select()
        .single();
    return MaintenanceRequestModel.fromJson(data);
  }
}
