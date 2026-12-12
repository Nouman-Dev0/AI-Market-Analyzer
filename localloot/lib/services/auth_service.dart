import '../models/app_user.dart';

/// CONTRACT for the storage duo: implement this with Firebase Authentication
/// (+ Firestore for the profile) and plug it in through ServiceRegistry.
///
/// When something goes wrong, throw Exception('Plain message for the user').
/// The app shows that message as it is, so translate Firebase error codes
/// ("wrong-password", "email-already-in-use") into friendly sentences.
abstract class AuthService {
  /// The signed-in user from a previous session, or null.
  Future<AppUser?> getCurrentUser();

  /// Creates the account and the profile document.
  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String phone, // already normalised, e.g. 03001234567
    required String city,
    required String password,
  });

  Future<AppUser> signIn({required String email, required String password});

  /// Sends the email verification link to the signed-in user.
  Future<void> sendVerificationEmail();

  /// Reloads the user from the server so emailVerified is up to date.
  Future<AppUser?> refreshUser();

  Future<void> signOut();

  Future<void> changePassword({required String oldPassword, required String newPassword});

  Future<AppUser> updateProfile({
    required String fullName,
    required String phone,
    required String city,
  });
}
