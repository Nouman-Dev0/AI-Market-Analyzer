import '../models/app_user.dart';

abstract class AuthService {
  Future<AppUser?> getCurrentUser();

  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String city,
    required String password,
  });

  Future<AppUser> signIn({
    required String email,
    required String password,
  });

  Future<void> sendVerificationEmail();

  Future<void> sendPasswordResetEmail(String email);

  Future<AppUser?> refreshUser();

  Future<void> signOut();

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  });

  Future<AppUser> updateProfile({
    required String fullName,
    required String phone,
    required String city,
  });
}