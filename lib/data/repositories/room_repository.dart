import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/room_model.dart';
import '../services/supabase_service.dart';
import '../services/app_cache.dart';
import '../../core/constants/supabase_constants.dart';
import '../../core/constants/utility_constants.dart';

class RoomRepository {
  final _svc = SupabaseService.instance;
  final _cache = AppCache.instance;

  bool _isMissingCapacityError(PostgrestException e) {
    final message =
        '${e.message} ${e.details ?? ''} ${e.hint ?? ''} ${e.code ?? ''}'
            .toLowerCase();
    return message.contains("could not find the 'capacity' column") ||
        (message.contains('pgrst204') && message.contains('capacity'));
  }

  Map<String, dynamic> _withoutCapacity(Map<String, dynamic> payload) {
    final next = Map<String, dynamic>.from(payload);
    next.remove('capacity');
    return next;
  }

  Future<List<RoomModel>> getRooms({
    required String landlordId,
    String? statusFilter,
    int page = 0,
  }) async {
    final cacheKey = 'rooms_${landlordId}_${statusFilter ?? 'all'}_$page';
    return _cache.getOrFetch(
      key: cacheKey,
      ttl: const Duration(minutes: 2),
      fetch: () async {
        var query = _svc.client
            .from(SupabaseConstants.rooms)
            .select();
        if (statusFilter != null) {
          query = query.eq('status', statusFilter) as dynamic;
        }
        final data = await (query as dynamic)
            .eq('landlord_id', landlordId)
            .order('floor')
            .order('room_number')
            .range(
              page * UtilityConstants.pageSize,
              (page + 1) * UtilityConstants.pageSize - 1,
            );
        return (data as List).map((e) => RoomModel.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<RoomModel> getRoom(String roomId) async {
    final data = await _svc.client
        .from(SupabaseConstants.rooms)
        .select()
        .eq('id', roomId)
        .single();
    return RoomModel.fromJson(data);
  }

  Future<RoomModel> createRoom(RoomModel room) async {
    final payload = room.toJson();
    late final Map<String, dynamic> data;
    try {
      data = await _svc.client
          .from(SupabaseConstants.rooms)
          .insert(payload)
          .select()
          .single();
    } on PostgrestException catch (e) {
      if (!_isMissingCapacityError(e)) rethrow;
      // Compatibility fallback for projects where migration is not yet applied
      // or schema cache has not reloaded.
      data = await _svc.client
          .from(SupabaseConstants.rooms)
          .insert(_withoutCapacity(payload))
          .select()
          .single();
    }
    _cache.invalidatePrefix('rooms_${room.landlordId}');
    return RoomModel.fromJson(data);
  }

  Future<RoomModel> updateRoom(RoomModel room) async {
    final payload = room.toJson();
    late final Map<String, dynamic> data;
    try {
      data = await _svc.client
          .from(SupabaseConstants.rooms)
          .update(payload)
          .eq('id', room.id)
          .select()
          .single();
    } on PostgrestException catch (e) {
      if (!_isMissingCapacityError(e)) rethrow;
      data = await _svc.client
          .from(SupabaseConstants.rooms)
          .update(_withoutCapacity(payload))
          .eq('id', room.id)
          .select()
          .single();
    }
    _cache.invalidatePrefix('rooms_${room.landlordId}');
    return RoomModel.fromJson(data);
  }

  Future<void> updateRoomStatus(String roomId, String status) async {
    await _svc.client
        .from(SupabaseConstants.rooms)
        .update({'status': status})
        .eq('id', roomId);
    _cache.invalidatePrefix('rooms_');
  }

  Future<void> deleteRoom(String roomId) async {
    await _svc.client
        .from(SupabaseConstants.rooms)
        .delete()
        .eq('id', roomId);
    _cache.invalidatePrefix('rooms_');
  }

  Future<int> getRoomCount(String landlordId) async {
    final res = await _svc.client
        .from(SupabaseConstants.rooms)
        .select()
        .eq('landlord_id', landlordId)
        .count(CountOption.exact);
    return res.count;
  }
}
