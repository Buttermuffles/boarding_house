import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/profile_model.dart';
import '../services/supabase_service.dart';
import '../../core/constants/supabase_constants.dart';

class AuthRepository {
  final _svc = SupabaseService.instance;
  static const _profileCacheKey = 'cached_auth_profile';
  static Future<SharedPreferences>? _prefsInstance;

  Future<SharedPreferences> get _prefs async =>
      _prefsInstance ??= SharedPreferences.getInstance();

  Future<ProfileModel> signIn({
    required String email,
    required String password,
  }) async {
    final res = await _svc.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    if (res.user == null) {
      throw Exception('Unable to sign in. Please verify your email and password.');
    }
    final profile = await _fetchProfile(res.user!.id);
    await _cacheProfile(profile);
    return profile;
  }

  Future<ProfileModel> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    final res = await _svc.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName, 'role': role},
    );
    if (res.user == null) {
      throw Exception(
        'Unable to sign up. Please verify your email address and try again.',
      );
    }
    // Profile trigger creates the row — fetch it with retry
    await Future.delayed(const Duration(milliseconds: 800));
    final profile = await _fetchProfile(res.user!.id);
    await _cacheProfile(profile);
    return profile;
  }

  Future<void> signOut() async {
    await _svc.auth.signOut();
    await _clearCachedProfile();
  }

  Future<void> sendPasswordReset(String email) =>
      _svc.auth.resetPasswordForEmail(email.trim());

  Future<ProfileModel?> restoreSession({
    ProfileModel? cachedProfile,
    bool refreshFromNetwork = true,
  }) async {
    final session = _svc.auth.currentSession;
    if (session == null) return null;

    if (cachedProfile != null && !refreshFromNetwork) {
      return cachedProfile;
    }

    final profile = await _fetchProfile(session.user.id);
    await _cacheProfile(profile);
    return profile;
  }

  Future<ProfileModel?> getCachedProfile() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_profileCacheKey);
    if (raw == null || raw.isEmpty) return null;
    return ProfileModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<ProfileModel> _fetchProfile(String userId) async {
    final data = await _svc.client
        .from(SupabaseConstants.profiles)
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (data == null) {
      throw Exception(
          'Unable to load profile. Your account may not be fully configured.',
      );
    }
    return ProfileModel.fromJson(data);
  }

  Future<void> updateProfile(ProfileModel profile) async {
    await _svc.client
        .from(SupabaseConstants.profiles)
        .update(profile.toJson())
        .eq('id', profile.id);
    await _cacheProfile(profile);
  }

  Future<void> _cacheProfile(ProfileModel profile) async {
    final prefs = await _prefs;
    await prefs.setString(_profileCacheKey, jsonEncode(profile.toJson()));
  }

  Future<void> _clearCachedProfile() async {
    final prefs = await _prefs;
    await prefs.remove(_profileCacheKey);
  }
}
