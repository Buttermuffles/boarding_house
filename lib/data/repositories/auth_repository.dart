import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    try {
      // Let auth exceptions propagate naturally — only wrap profile-fetch errors.
      final res = await _svc.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = res.user;
      if (user == null) {
        throw Exception('Unable to sign in. Please check your email and password.');
      }

      try {
        final profile = await _fetchProfile(user.id);
        await _cacheProfile(profile);
        return profile;
      } catch (profileError) {
        // Auth succeeded but profile row is missing — fall back to user metadata.
        final fallbackProfile = _profileFromUser(user);
        await _cacheProfile(fallbackProfile);
        return fallbackProfile;
      }
    } on AuthException catch (e) {
      // Provide better error messages for common auth errors
      if (e.message.contains('No API key found')) {
        throw Exception('Server configuration error: Missing API key. Please contact support.');
      } else if (e.message.contains('Invalid login credentials')) {
        throw Exception('Invalid email or password.');
      } else if (e.message.contains('User not found')) {
        throw Exception('User not found. Please check your email.');
      } else if (e.message.contains('Email not confirmed')) {
        throw Exception('Please verify your email before logging in.');
      }
      rethrow;
    } catch (e) {
      if (e.toString().contains('No API key found')) {
        throw Exception('Server configuration error: Missing API key. Please contact support.');
      }
      rethrow;
    }
  }

  ProfileModel _profileFromUser(User user) {
    final userMeta = user.userMetadata ?? <String, dynamic>{};
    final appMeta = user.appMetadata;
    final role = (userMeta['role'] ?? appMeta['role'] ?? 'tenant').toString();
    final fullName = (userMeta['full_name'] ?? appMeta['full_name'] ?? user.email ?? 'Demo User').toString();
    final isActive = (userMeta['is_active'] ?? appMeta['is_active'] ?? true) == true;

    return ProfileModel(
      id: user.id,
      role: role,
      isActive: isActive,
      fullName: fullName,
      email: user.email,
      phone: user.phone,
      avatarUrl: userMeta['avatar_url'] as String?,
      emergencyContactName: userMeta['emergency_contact_name'] as String?,
      emergencyContactPhone: userMeta['emergency_contact_phone'] as String?,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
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

    final user = res.user!;
    final profile = await _resolveSignedUpProfile(user);
    await _cacheProfile(profile);
    return profile;
  }

  Future<ProfileModel> _resolveSignedUpProfile(User user) async {
    const attempts = 5;
    for (var attempt = 0; attempt < attempts; attempt++) {
      try {
        return await _fetchProfile(user.id);
      } catch (_) {
        if (attempt == attempts - 1) break;
        await Future.delayed(const Duration(milliseconds: 400));
      }
    }

    final fallbackProfile = _profileFromUser(user);
    try {
      await _svc.client
          .from(SupabaseConstants.profiles)
          .upsert(fallbackProfile.toJson(), onConflict: 'id');
    } catch (_) {
      // If the profile table is unavailable or the insert fails, fall back to the user metadata.
    }
    return fallbackProfile;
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

    try {
      final profile = await _fetchProfile(session.user.id);
      await _cacheProfile(profile);
      return profile;
    } catch (_) {
      final user = session.user;
      final fallbackProfile = _profileFromUser(user);
      await _cacheProfile(fallbackProfile);
      return fallbackProfile;
    }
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
