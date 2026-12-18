import 'package:firebase_auth/firebase_auth.dart';

/// [toString] is the plain sentence to show, as errorMessage() expects.
class EmailNotVerifiedException implements Exception {
  const EmailNotVerifiedException();

  @override
  String toString() =>
      'Please verify your email before posting. Open Profile and tap Verify email.';
}

/// Whether [user]'s email is verified, with a token that says so too.
///
/// The email may have been verified in a browser since login, and the cached
/// token then still says it is not, so the server would refuse the request.
Future<bool> confirmEmailVerified(User user) async {
  if (!user.emailVerified) await user.reload();
  final verified = FirebaseAuth.instance.currentUser?.emailVerified ?? false;
  if (!verified) return false;

  final token = await user.getIdTokenResult();
  if (token.claims?['email_verified'] != true) await user.getIdToken(true);
  return true;
}
