import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);
  final SupabaseClient _client;

  @override
  Stream<void> get authChanges => _client.auth.onAuthStateChange.map((_) {});

  @override
  Future<UserProfile?> loadProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final row = await _client
        .from('profiles')
        .select('id, full_name, student_staff_id, role, is_active')
        .eq('id', user.id)
        .single();
    return UserProfile(
      id: user.id,
      email: user.email ?? '',
      fullName: row['full_name'] as String,
      studentStaffId: row['student_staff_id'] as String? ?? '',
      role: row['role'] as String,
      isActive: row['is_active'] as bool,
    );
  }

  Future<void> _authCall(Future<void> Function() action) async {
    try {
      await action();
    } on AuthException catch (error) {
      final message = switch (error.code) {
        'invalid_credentials' => 'Incorrect email or password.',
        'email_not_confirmed' => 'Please confirm your email before logging in.',
        'user_already_exists' => 'An account with this email already exists.',
        'weak_password' => 'Please choose a stronger password.',
        'over_email_send_rate_limit' || 'over_request_rate_limit' => 'Too many attempts. Please wait and try again.',
        'signup_disabled' => 'Registration is currently unavailable.',
        _ => 'Unable to authenticate. Check your connection and try again.',
      };
      throw AuthFailure(message);
    }
  }

  @override
  Future<void> login(String email, String password) => _authCall(() async {
    await _client.auth.signInWithPassword(email: email, password: password);
  });

  @override
  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    required String studentStaffId,
    required String role,
  }) => _authCall(() async {
    await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName, 'student_staff_id': studentStaffId, 'role': role},
    );
  });

  @override
  Future<void> logout() async {
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // The SDK clears the local session before requesting server revocation.
      // An offline revocation must not restore an already-cleared identity.
      if (_client.auth.currentSession != null) rethrow;
    }
  }

  @override
  Future<void> updateProfile({required String fullName, required String studentStaffId}) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthFailure('Please log in again.');
    await _client
        .from('profiles')
        .update({'full_name': fullName, 'student_staff_id': studentStaffId})
        .eq('id', user.id);
  }
}
