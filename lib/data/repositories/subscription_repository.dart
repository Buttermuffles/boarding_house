import '../models/subscription_plan_model.dart';
import '../services/supabase_service.dart';
import '../../core/constants/supabase_constants.dart';

class SubscriptionRepository {
  final _svc = SupabaseService.instance;

  Future<List<SubscriptionPlanModel>> getPlans() async {
    final data = await _svc.client
        .from(SupabaseConstants.subscriptionPlans)
        .select()
        .eq('is_active', true)
        .order('price_monthly');
    return data.map((e) => SubscriptionPlanModel.fromJson(e)).toList();
  }

  Future<LandlordSubscriptionModel?> getMySubscription(
      String landlordId) async {
    final data = await _svc.client
        .from(SupabaseConstants.landlordSubscriptions)
        .select('*, subscription_plans(*)')
        .eq('landlord_id', landlordId)
        .maybeSingle();
    if (data == null) return null;
    return LandlordSubscriptionModel.fromJson(data);
  }

  Future<bool> canAddRoom(String landlordId, int currentRoomCount) async {
    final sub = await getMySubscription(landlordId);
    if (sub?.plan?.maxRooms == null) return true; // unlimited
    return currentRoomCount < sub!.plan!.maxRooms!;
  }

  Future<bool> canAddTenant(
      String landlordId, int currentTenantCount) async {
    final sub = await getMySubscription(landlordId);
    if (sub?.plan?.maxTenants == null) return true; // unlimited
    return currentTenantCount < sub!.plan!.maxTenants!;
  }

  Future<bool> hasFeature(String landlordId, String featureKey) async {
    final sub = await getMySubscription(landlordId);
    return sub?.plan?.hasFeature(featureKey) ?? false;
  }
}
