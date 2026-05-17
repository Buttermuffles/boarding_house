import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/models/profile_model.dart';
import '../../../data/repositories/auth_repository.dart';

// ── State ────────────────────────────────────────────────────────────────────

abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  final ProfileModel profile;
  const AuthAuthenticated(this.profile);
  @override
  List<Object?> get props => [profile];
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── Cubit ────────────────────────────────────────────────────────────────────

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _repo;

  AuthCubit({AuthRepository? repo})
      : _repo = repo ?? AuthRepository(),
        super(const AuthInitial());

  Future<void> restoreSession() async {
    final cachedProfile = await _repo.getCachedProfile();
    if (cachedProfile != null) {
      emit(AuthAuthenticated(cachedProfile));
      unawaited(_refreshSession(cachedProfile));
    } else {
      emit(const AuthLoading());
      await _refreshSession(null);
    }
  }

  Future<void> _refreshSession(ProfileModel? cachedProfile) async {
    try {
      final profile = await _repo.restoreSession(
        cachedProfile: cachedProfile,
        refreshFromNetwork: true,
      );

      if (profile != null) {
        if (cachedProfile == null || profile != cachedProfile) {
          emit(AuthAuthenticated(profile));
        }
      } else {
        emit(const AuthUnauthenticated());
      }
    } catch (_) {
      if (cachedProfile == null) {
        emit(const AuthUnauthenticated());
      }
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    emit(const AuthLoading());
    try {
      final profile = await _repo.signIn(email: email, password: password);
      emit(AuthAuthenticated(profile));
    } catch (e) {
      emit(AuthError(_parseError(e)));
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    emit(const AuthLoading());
    try {
      final profile = await _repo.signUp(
        email: email,
        password: password,
        fullName: fullName,
        role: role,
      );
      emit(AuthAuthenticated(profile));
    } catch (e) {
      emit(AuthError(_parseError(e)));
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    emit(const AuthUnauthenticated());
  }

  Future<void> sendPasswordReset(String email) async {
    emit(const AuthLoading());
    try {
      await _repo.sendPasswordReset(email);
      emit(const AuthUnauthenticated());
    } catch (e) {
      emit(AuthError(_parseError(e)));
    }
  }

  String _parseError(Object e) {
    // Strip leading 'Exception: ' wrapper(s) to expose the real Supabase message.
    String msg = e.toString();
    while (msg.startsWith('Exception: ')) {
      msg = msg.substring('Exception: '.length);
    }
    final lower = msg.toLowerCase();

    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid login') ||
        lower.contains('invalid email') ||
        lower.contains('invalid password')) {
      return 'Invalid email or password.';
    }
    if (lower.contains('no api key found') ||
        lower.contains('missing api key') ||
        lower.contains('apikey') ||
        lower.contains('invalid api key')) {
      return 'Supabase API key is missing/invalid. Check SUPABASE_ANON_KEY in .env and project API settings.';
    }
    if (lower.contains('already registered')) return 'Email already in use.';
    if (lower.contains('status code 500') ||
        lower.contains('internal server error') ||
        lower.contains('/auth/v1/token')) {
      return 'Supabase authentication service returned an internal error (500). Please repair demo auth users in Supabase and try again.';
    }
    if (lower.contains('failed host lookup') ||
        lower.contains('socketexception') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('timed out') ||
        lower.contains('clientexception') ||
        lower.contains('network')) {
      return 'Network error. Please check your connection and try again.';
    }
    if (lower.contains('inactive')) {
      return 'Your account is inactive. Please contact system administrator.';
    }
    if (lower.contains('profile') && lower.contains('configured')) {
      return 'Unable to load your account profile. Please contact support.';
    }
    // Return the real message so the user/developer can see what Supabase says.
    return msg;
  }
}
