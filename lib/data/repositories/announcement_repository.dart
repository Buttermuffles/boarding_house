import '../models/announcement_model.dart';
import '../services/supabase_service.dart';
import '../../core/constants/supabase_constants.dart';
import '../../core/constants/utility_constants.dart';

class AnnouncementRepository {
  final _svc = SupabaseService.instance;

  Future<List<AnnouncementModel>> getLandlordAnnouncements({
    required String landlordId,
    int page = 0,
  }) async {
    final query = _svc.client
        .from(SupabaseConstants.announcements)
        .select();
    final data = await query
        .eq('landlord_id', landlordId)
        .order('created_at', ascending: false)
        .range(
          page * UtilityConstants.pageSize,
          (page + 1) * UtilityConstants.pageSize - 1,
        );
    return data.map((e) => AnnouncementModel.fromJson(e)).toList();
  }

  Future<List<AnnouncementModel>> getTenantAnnouncements({
    required String userId,
    int page = 0,
  }) async {
    final query = _svc.client
        .from(SupabaseConstants.announcements)
        .select();
    final data = await query
        .eq('is_active', true)
        .order('created_at', ascending: false)
        .range(
          page * UtilityConstants.pageSize,
          (page + 1) * UtilityConstants.pageSize - 1,
        );

    // Mark reads
    final reads = await _svc.client
        .from(SupabaseConstants.announcementReads)
        .select('announcement_id')
        .eq('user_id', userId);
    final readIds = reads.map((r) => r['announcement_id'] as String).toSet();

    return data.map((e) {
      final m = AnnouncementModel.fromJson(e);
      return m.copyWith(isRead: readIds.contains(m.id));
    }).toList();
  }

  Future<AnnouncementModel> createAnnouncement(
      AnnouncementModel announcement) async {
    final data = await _svc.client
        .from(SupabaseConstants.announcements)
        .insert(announcement.toJson())
        .select()
        .single();
    return AnnouncementModel.fromJson(data);
  }

  Future<AnnouncementModel> updateAnnouncement(
      AnnouncementModel announcement) async {
    final data = await _svc.client
        .from(SupabaseConstants.announcements)
        .update(announcement.toJson())
        .eq('id', announcement.id)
        .select()
        .single();
    return AnnouncementModel.fromJson(data);
  }

  Stream<List<AnnouncementModel>> watchLandlordAnnouncements({
    required String landlordId,
  }) {
    return _svc.client
        .from(SupabaseConstants.announcements)
        .stream(primaryKey: ['id'])
        .eq('landlord_id', landlordId)
        .order('created_at', ascending: false)
        .execute()
        .map((data) => (data as List)
            .cast<Map<String, dynamic>>()
            .map(AnnouncementModel.fromJson)
            .toList());
  }

  Stream<List<AnnouncementModel>> watchTenantAnnouncements({
    required String userId,
  }) {
    return _svc.client
        .from(SupabaseConstants.announcements)
        .stream(primaryKey: ['id'])
        .eq('is_active', true)
        .order('created_at', ascending: false)
        .execute()
        .map((data) => (data as List)
            .cast<Map<String, dynamic>>()
            .map(AnnouncementModel.fromJson)
            .toList());
  }

  Future<void> deleteAnnouncement(String id) async {
    await _svc.client
        .from(SupabaseConstants.announcements)
        .delete()
        .eq('id', id);
  }

  Future<void> markAsRead(String announcementId, String userId) async {
    await _svc.client.from(SupabaseConstants.announcementReads).upsert({
      'announcement_id': announcementId,
      'user_id': userId,
    }, onConflict: 'announcement_id,user_id');
  }
}
