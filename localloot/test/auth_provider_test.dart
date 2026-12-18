import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/models/app_user.dart'; // Imports the app user data model
import 'package:localloot/providers/auth_provider.dart'; // Imports the auth provider
import 'package:localloot/services/auth_service.dart'; // Imports the auth service
import 'package:localloot/services/service_registry.dart'; // Imports the service registry

class _FakeAuth implements AuthService { // A fake version of the auth service
  bool verified = false; // Remembers "verified"; starts as no
  Object? failure; // thrown when loading the account or sending an email
  int emailsSent = 0; // How many emails were sent

  AppUser get _user => AppUser( // The test user
      id: 'u', fullName: 'A B', email: 'a@b.com', phone: '', city: '', emailVerified: verified); // With made-up details

  @override // Replaces the version from the parent class
  Future<AppUser> signUp({ // Creates an account
    required String fullName, // Takes the person's full name (required)
    required String email, // Takes the email address (required)
    required String phone, // Takes the phone number (required)
    required String city, // Takes the city (required)
    required String password, // Takes the password (required)
  }) async => // Returns the user
      _user; // The test user

  @override // Replaces the version from the parent class
  Future<AppUser> signIn({required String email, required String password}) async => _user; // Logging in always works

  @override // Replaces the version from the parent class
  Future<AppUser?> refreshUser() async => failure == null ? _user : throw failure!; // Fails when the test wants it to

  @override // Replaces the version from the parent class
  Future<AppUser?> getCurrentUser() async => failure == null ? _user : throw failure!; // Fails when the test wants it to

  @override // Replaces the version from the parent class
  Future<void> sendVerificationEmail() async => failure == null ? emailsSent++ : throw failure!; // Counts the email, or fails

  @override // Replaces the version from the parent class
  Future<void> signOut() async {} // Logging out does nothing here

  @override // Replaces the version from the parent class
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation); // Any method not faked here fails the test
}

void main() { // The tests start here
  late _FakeAuth service; // The fake account service
  late AuthProvider auth; // Holds the auth

  setUp(() { // Runs before every test
    ServiceRegistry.auth = service = _FakeAuth(); // Uses a fake auth service in the test
    auth = AuthProvider(); // The real account logic
  });

  Future<void> signUp() => // Signs up the test user
      auth.signUp(fullName: 'A B', email: 'a@b.com', phone: '', city: '', password: 'password1'); // With made-up details

  test('signup asks for verification until the email is verified', () async { // Test: signup asks for verification until the email is verified
    await signUp(); // Signs up
    expect(auth.awaitingVerification, isTrue); // Checks that auth.awaitingVerification is true
    expect(service.emailsSent, 1); // Checks that service.emailsSent is 1

    await auth.checkVerified(); // Presses "I have verified"
    expect(auth.awaitingVerification, isTrue); // Checks that auth.awaitingVerification is true

    service.verified = true; // Now the email is verified
    await auth.checkVerified(); // Presses "I have verified"
    expect(auth.awaitingVerification, isFalse); // Checks that auth.awaitingVerification is false
  });

  test('logging in or restarting does not skip verification', () async { // Test: logging in or restarting does not skip verification
    await auth.signIn('a@b.com', 'password1'); // Logs in
    expect(auth.awaitingVerification, isTrue); // Checks that auth.awaitingVerification is true
    expect(service.emailsSent, 0); // Checks that service.emailsSent is 0

    final restarted = AuthProvider(); // The app is opened again
    await restarted.init(); // Loads the account
    expect(restarted.awaitingVerification, isTrue); // Checks that restarted.awaitingVerification is true

    service.verified = true; // Now the email is verified
    await restarted.init(); // Loads the account
    expect(restarted.awaitingVerification, isFalse); // Checks that restarted.awaitingVerification is false
  });

  test('signup succeeds when only the email could not be sent', () async { // Test: signup succeeds when only the email could not be sent
    service.failure = Exception('offline'); // Now there is no internet
    expect(await auth.signUp(fullName: 'A B', email: 'a@b.com', phone: '', city: '', password: 'p'), isTrue); // Checks that the result is as expected
    expect(auth.awaitingVerification, isTrue); // Checks that auth.awaitingVerification is true
    expect(auth.error, contains('Resend link')); // Checks that the result is as expected
  });

  test('starting offline is not a logout, and can be tried again', () async { // Test: starting offline is not a logout, and can be tried again
    service // Changes the fake service
      ..verified = true // The email is verified
      ..failure = Exception('No internet.'); // Everything fails now
    await auth.init(); // Loads the account
    expect(auth.initialized, isTrue); // Checks that auth.initialized is true
    expect(auth.startError, 'No internet.'); // Checks that auth.startError is 'No internet.'

    service.failure = null; // The internet is back
    await auth.init(); // Loads the account
    expect(auth.startError, isNull); // Checks that auth.startError is null
    expect(auth.user, isNotNull); // Checks that auth.user is set
  });

  test('coming back from the email app checks without messages', () async { // Test: coming back from the email app checks without messages
    await signUp(); // Signs up
    await auth.checkVerifiedQuietly(); // Checks without showing anything
    expect([auth.info, auth.error], [null, null]); // Checks that the result is as expected

    service.failure = Exception('offline'); // Now there is no internet
    await auth.checkVerifiedQuietly(); // Checks without showing anything
    expect(auth.error, isNull); // Checks that auth.error is null

    service // Changes the fake service
      ..failure = null // Nothing fails any more
      ..verified = true; // The email is verified
    await auth.checkVerifiedQuietly(); // Checks without showing anything
    expect(auth.awaitingVerification, isFalse); // Checks that auth.awaitingVerification is false
  });
}
