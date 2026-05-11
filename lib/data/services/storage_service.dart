import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../../core/constants/supabase_constants.dart';

class StorageService {
  final _supabase = SupabaseService.instance;

  Future<String> uploadAvatar(String userId, File file) async {
    final path = '$userId/avatar.jpg';
    await _supabase.storage.from(SupabaseConstants.avatarsBucket).upload(
          path,
          file,
          fileOptions: const FileOptions(upsert: true),
        );
    return _supabase.storage
        .from(SupabaseConstants.avatarsBucket)
        .getPublicUrl(path);
  }

  Future<String> uploadRoomPhoto(String roomId, File file, int index) async {
    final path = '$roomId/photo_$index.jpg';
    await _supabase.storage.from(SupabaseConstants.roomPhotosBucket).upload(
          path,
          file,
          fileOptions: const FileOptions(upsert: true),
        );
    return _supabase.storage
        .from(SupabaseConstants.roomPhotosBucket)
        .getPublicUrl(path);
  }

  Future<String> uploadMeterPhoto(
      String userId, String billId, File file) async {
    final path = '$userId/$billId.jpg';
    await _supabase.storage
        .from(SupabaseConstants.meterPhotosBucket)
        .upload(path, file, fileOptions: const FileOptions(upsert: true));
    return _supabase.storage
        .from(SupabaseConstants.meterPhotosBucket)
        .createSignedUrl(path, 60 * 60 * 24 * 7);
  }

  Future<String> uploadRequestPhoto(
      String requestId, File file, int index) async {
    final path = '$requestId/photo_$index.jpg';
    await _supabase.storage
        .from(SupabaseConstants.requestPhotosBucket)
        .upload(path, file, fileOptions: const FileOptions(upsert: true));
    return _supabase.storage
        .from(SupabaseConstants.requestPhotosBucket)
        .createSignedUrl(path, 60 * 60 * 24);
  }
}
