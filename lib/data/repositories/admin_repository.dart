import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../../core/constants/supabase_constants.dart';

class AdminRepository {
  final _svc = SupabaseService.instance;
  bool _supportsProfileIsActive = true;

  bool _isMissingProfileActive(PostgrestException e) {
    final message = '${e.message ?? ''} ${e.details ?? ''} ${e.hint ?? ''}'.toLowerCase();
    return message.contains('profiles.is_active') || message.contains('could not find the column "is_active"');
  }

  Future<List<Map<String, dynamic>>> _fetchProfiles(String role) async {
    final allProfiles = await _selectProfilesWithOptionalIsActive();
    return allProfiles
        .where((profile) => ((profile['role'] as String?) ?? '').toLowerCase().trim() == role)
        .toList();
  }

  Future<List<Map<String, dynamic>>> _selectProfilesWithOptionalIsActive() async {
    final data = await _svc.client
        .from(SupabaseConstants.profiles)
        .select('id, full_name, role, created_at')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<List<Map<String, dynamic>>> getLandlords() async {
    return _fetchProfiles('landlord');
  }

  Stream<List<Map<String, dynamic>>> watchLandlords() {
    return _svc.client
        .from(SupabaseConstants.profiles)
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .execute()
        .map((data) => (data as List)
            .cast<Map<String, dynamic>>()
            .where((profile) => ((profile['role'] as String?) ?? '').toLowerCase().trim() == 'landlord')
            .toList());
  }

  Future<List<Map<String, dynamic>>> getTenants() async {
    return _fetchProfiles('tenant');
  }

  Stream<List<Map<String, dynamic>>> watchTenants() {
    return _svc.client
        .from(SupabaseConstants.profiles)
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .execute()
        .map((data) => (data as List)
            .cast<Map<String, dynamic>>()
            .where((profile) => ((profile['role'] as String?) ?? '').toLowerCase().trim() == 'tenant')
            .toList());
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

  Future<Map<String, dynamic>> getAdminSummary() async {
    final profilesData = await _svc.client
        .from(SupabaseConstants.profiles)
        .select('id, role');
    final subscriptionsData = await _svc.client
        .from(SupabaseConstants.landlordSubscriptions)
        .select('id, status');
    final paymentsData = await _svc.client
        .from(SupabaseConstants.payments)
        .select('amount, amount_paid, status');
    final roomsData = await _svc.client
        .from(SupabaseConstants.rooms)
        .select('id, status');

    final profiles = List<Map<String, dynamic>>.from(profilesData);
    final landlords = profiles
        .where((profile) => ((profile['role'] as String?) ?? '').toLowerCase().trim() == 'landlord')
        .toList();
    final tenants = profiles
        .where((profile) => ((profile['role'] as String?) ?? '').toLowerCase().trim() == 'tenant')
        .toList();
    final subscriptions = List<Map<String, dynamic>>.from(subscriptionsData);
    final payments = List<Map<String, dynamic>>.from(paymentsData);
    final rooms = List<Map<String, dynamic>>.from(roomsData);

    final totalRevenue = payments.fold<double>(0.0, (sum, payment) {
      final amountPaid = (payment['amount_paid'] as num?)?.toDouble() ?? 0.0;
      return sum + amountPaid;
    });

    final outstandingBalance = payments.fold<double>(0.0, (sum, payment) {
      final amount = (payment['amount'] as num?)?.toDouble() ?? 0.0;
      final amountPaid = (payment['amount_paid'] as num?)?.toDouble() ?? 0.0;
      final status = (payment['status'] as String?)?.toLowerCase() ?? '';
      if (status == 'pending' || status == 'overdue' || status == 'partial') {
        return sum + (amount - amountPaid).clamp(0.0, double.infinity);
      }
      return sum;
    });

    final activeSubscriptions = subscriptions.where((sub) => (sub['status'] as String?)?.toLowerCase() == 'active').length;
    final expiredSubscriptions = subscriptions.where((sub) => (sub['status'] as String?)?.toLowerCase() == 'expired').length;
    final occupiedRooms = rooms.where((room) => (room['status'] as String?)?.toLowerCase() == 'occupied').length;

    return {
      'totalLandlords': landlords.length,
      'totalTenants': tenants.length,
      'totalSubscriptions': subscriptions.length,
      'activeSubscriptions': activeSubscriptions,
      'expiredSubscriptions': expiredSubscriptions,
      'totalRooms': rooms.length,
      'occupiedRooms': occupiedRooms,
      'totalRevenue': totalRevenue,
      'outstandingBalance': outstandingBalance,
    };
  }

  Future<List<Map<String, dynamic>>> getPayments() async {
    final data = await _svc.client
        .from(SupabaseConstants.payments)
        .select('id, tenant_id, landlord_id, payment_type, amount, amount_paid, due_date, billing_month, status, reference_no, created_at')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<List<Map<String, dynamic>>> getUtilityBills() async {
    final data = await _svc.client
        .from(SupabaseConstants.utilityBills)
        .select('id, tenant_id, landlord_id, room_id, utility_type, billing_month, total_amount, status, created_at')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<void> setProfileActive({
    required String userId,
    required bool isActive,
  }) async {
    try {
      await _svc.client
          .from(SupabaseConstants.profiles)
          .update({'is_active': isActive, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', userId);
    } on PostgrestException catch (e) {
      if (_isMissingProfileActive(e)) {
        _supportsProfileIsActive = false;
      } else {
        rethrow;
      }
    }

    try {
      await _svc.client
          .from(SupabaseConstants.tenants)
          .update({'is_active': isActive, 'updated_at': DateTime.now().toIso8601String()})
          .eq('user_id', userId);
    } on PostgrestException catch (e) {
      if (!_isMissingProfileActive(e)) rethrow;
    }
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

  /// Calls the `get_all_accounts` RPC (security definer) to fetch every
  /// profile joined with auth.users email, subscription plan, and room number.
  Future<List<Map<String, dynamic>>> getAllAccounts() async {
    final data = await _svc.client.rpc('get_all_accounts');
    return List<Map<String, dynamic>>.from(data as List);
  }

  /// Creates a new user via Supabase Auth sign-up, then upserts the profile
  /// row with the chosen role and display name.
  ///
  /// NOTE: This uses the anon key and relies on email confirmation being
  /// disabled (or the project allowing sign-up). The profile row is written
  /// by the trigger / by this call. For production, route this through an
  /// Edge Function with the service role key so email confirmation can be
  /// skipped and the role can be set server-side.
  Future<void> createAccount({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    final response = await _svc.client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName, 'role': role},
    );

    final userId = response.user?.id;
    if (userId == null) {
      throw Exception('Sign-up failed — no user returned. Check email confirmation settings.');
    }

    // Upsert the profile so the role and name are set even if the DB trigger
    // doesn't propagate the metadata automatically.
    await _svc.client.from(SupabaseConstants.profiles).upsert({
      'id': userId,
      'full_name': fullName,
      'role': role,
    });
  }
}
