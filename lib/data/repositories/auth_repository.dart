import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.studentStaffId,
    required this.role,
    required this.isActive,
  });
  final String id, email, fullName, studentStaffId, role;
  final bool isActive;
  @override
  List<Object?> get props => [id, email, fullName, studentStaffId, role, isActive];
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
}

abstract class AuthRepository {
  Stream<void> get authChanges;
  Future<UserProfile?> loadProfile();
  Future<void> login(String email, String password);
  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    required String studentStaffId,
    required String role,
  });
  Future<void> logout();
  Future<void> updateProfile({required String fullName, required String studentStaffId});
}
