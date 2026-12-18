import '../models/app_user.dart'; // Imports the app user data model

abstract class AuthService { // Lists what every auth service must be able to do
  Future<AppUser?> getCurrentUser(); // Gets the person who is logged in

  Future<AppUser> signUp({ // Creates an account
    required String fullName, // Takes the person's full name (required)
    required String email, // Takes the email address (required)
    required String phone, // Takes the phone number (required)
    required String city, // Takes the city (required)
    required String password, // Takes the password (required)
  });

  Future<AppUser> signIn({ // Logs in
    required String email, // Takes the email address (required)
    required String password, // Takes the password (required)
  });

  Future<void> sendVerificationEmail(); // Sends the verification link

  Future<void> sendPasswordResetEmail(String email); // Sends the password reset link

  Future<AppUser?> refreshUser(); // Loads the account again

  Future<void> signOut(); // Logs out

  Future<void> changePassword({ // Changes the password
    required String oldPassword, // Takes the current password (required)
    required String newPassword, // Takes the new password (required)
  });

  Future<AppUser> updateProfile({ // Saves the profile
    required String fullName, // Takes the person's full name (required)
    required String phone, // Takes the phone number (required)
    required String city, // Takes the city (required)
  });
}