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
    var query = _svc.client
        .from(SupabaseConstants.maintenanceRequests)
        .select();
    if (landlordId != null) query = query.eq('landlord_id', landlordId);
    if (tenantId != null) query = query.eq('tenant_id', tenantId);
    if (statusFilter != null) query = query.eq('status', statusFilter);

    final data = await query
        .order('created_at', ascending: false)
        .range(
          page * UtilityConstants.pageSize,
          (page + 1) * UtilityConstants.pageSize - 1,
        );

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

  Stream<List<MaintenanceRequestModel>> watchRequests({
    String? landlordId,
    String? tenantId,
    String? statusFilter,
  }) {
    return _svc.client
        .from(SupabaseConstants.maintenanceRequests)
        .stream(primaryKey: ['id'])
        .execute()
        .map((data) {
      var requests = (data as List).cast<Map<String, dynamic>>();
      // Filter by landlord_id if provided
      if (landlordId != null) {
        requests = requests.where((r) => r['landlord_id'] == landlordId).toList();
      }
      // Filter by tenant_id if provided
      if (tenantId != null) {
        requests = requests.where((r) => r['tenant_id'] == tenantId).toList();
      }
      // Filter by status if provided
      if (statusFilter != null) {
        requests = requests.where((r) => r['status'] == statusFilter).toList();
      }
      // Sort by created_at descending
      requests.sort((a, b) => (b['created_at'] as String? ?? '').compareTo(a['created_at'] as String? ?? ''));
      return requests
          .map((e) => MaintenanceRequestModel.fromJson(e))
          .toList();
    });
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
