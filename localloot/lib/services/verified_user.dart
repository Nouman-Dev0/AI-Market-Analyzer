import 'package:firebase_auth/firebase_auth.dart'; // Imports Firebase login

/// [toString] is the plain sentence to show, as errorMessage() expects.
class EmailNotVerifiedException implements Exception { // An error type: email not verified exception
  const EmailNotVerifiedException(); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  String toString() => // The text of this error
      'Please verify your email before posting. Open Profile and tap Verify email.'; // Tells the user what to do
}

/// Whether [user]'s email is verified, with a token that says so too.
///
/// The email may have been verified in a browser since login, and the cached
/// token then still says it is not, so the server would refuse the request.
Future<bool> confirmEmailVerified(User user) async { // Checks the email and refreshes the login
  if (!user.emailVerified) await user.reload(); // Asks Firebase again when it is not verified
  final verified = FirebaseAuth.instance.currentUser?.emailVerified ?? false; // Whether it is verified now
  if (!verified) return false; // Stops when it is not

  final token = await user.getIdTokenResult(); // Reads the login token
  if (token.claims?['email_verified'] != true) await user.getIdToken(true); // Gets a new token when the old one is outdated
  return true; // Returns yes
}
