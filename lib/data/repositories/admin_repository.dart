import '../services/supabase_service.dart';
import '../../core/constants/supabase_constants.dart';

class AdminRepository {
  final _svc = SupabaseService.instance;

  Future<List<Map<String, dynamic>>> getLandlords() async {
    final data = await _svc.client
        .from(SupabaseConstants.profiles)
        .select('id, full_name, role, is_active, created_at')
        .eq('role', 'landlord')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Stream<List<Map<String, dynamic>>> watchLandlords() {
    return _svc.client
        .from(SupabaseConstants.profiles)
        .stream(primaryKey: ['id'])
        .eq('role', 'landlord')
        .order('created_at', ascending: false)
        .execute()
        .map((data) => (data as List).cast<Map<String, dynamic>>().toList());
  }

  Future<List<Map<String, dynamic>>> getTenants() async {
    final data = await _svc.client
        .from(SupabaseConstants.profiles)
        .select('id, full_name, role, is_active, created_at')
        .eq('role', 'tenant')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Stream<List<Map<String, dynamic>>> watchTenants() {
    return _svc.client
        .from(SupabaseConstants.profiles)
        .stream(primaryKey: ['id'])
        .eq('role', 'tenant')
        .order('created_at', ascending: false)
        .execute()
        .map((data) => (data as List).cast<Map<String, dynamic>>().toList());
  }

  Future<List<Map<String, dynamic>>> getLandlordSubscriptions() async {
    final data = await _svc.client
        .from(SupabaseConstants.landlordSubscriptions)
        .select('id, landlord_id, status, billing_cycle, current_period_end, subscription_plans(name, slug), profiles!landlord_subscriptions_landlord_id_fkey(full_name)')
        .order('current_period_end', ascending: true);
    return List<Map<String, dynamic>>.from(data);
  }

  Stream<List<Map<String, dynamic>>> watchLandlordSubscriptions() {
    return _svc.client
        .from(SupabaseConstants.landlordSubscriptions)
        .stream(primaryKey: ['id'])
        .execute()
        .map((data) {
          final list = (data as List).cast<Map<String, dynamic>>();
          // Sort by current_period_end in ascending order
          list.sort((a, b) => (a['current_period_end'] as String? ?? '').compareTo(b['current_period_end'] as String? ?? ''));
          return list;
        });
  }

  Future<void> setProfileActive({
    required String userId,
    required bool isActive,
  }) async {
    await _svc.client
        .from(SupabaseConstants.profiles)
        .update({'is_active': isActive, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', userId);

    await _svc.client
        .from(SupabaseConstants.tenants)
        .update({'is_active': isActive, 'updated_at': DateTime.now().toIso8601String()})
        .eq('user_id', userId);
  }

  Future<void> setSubscriptionStatus({
    required String subscriptionId,
    required String status,
  }) async {
    await _svc.client
        .from(SupabaseConstants.landlordSubscriptions)
        .update({'status': status, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', subscriptionId);
  }
}
