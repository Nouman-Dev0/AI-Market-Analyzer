import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/models/app_user.dart';
import 'package:localloot/providers/auth_provider.dart';
import 'package:localloot/services/auth_service.dart';
import 'package:localloot/services/service_registry.dart';

class _FakeAuth implements AuthService {
  bool verified = false;
  Object? failure; // thrown when loading the account or sending an email
  int emailsSent = 0;

  AppUser get _user => AppUser(
      id: 'u', fullName: 'A B', email: 'a@b.com', phone: '', city: '', emailVerified: verified);

  @override
  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String city,
    required String password,
  }) async =>
      _user;

  @override
  Future<AppUser> signIn({required String email, required String password}) async => _user;

  @override
  Future<AppUser?> refreshUser() async => failure == null ? _user : throw failure!;

  @override
  Future<AppUser?> getCurrentUser() async => failure == null ? _user : throw failure!;

  @override
  Future<void> sendVerificationEmail() async => failure == null ? emailsSent++ : throw failure!;

  @override
  Future<void> signOut() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeAuth service;
  late AuthProvider auth;

  setUp(() {
    ServiceRegistry.auth = service = _FakeAuth();
    auth = AuthProvider();
  });

  Future<void> signUp() =>
      auth.signUp(fullName: 'A B', email: 'a@b.com', phone: '', city: '', password: 'password1');

  test('signup asks for verification until the email is verified', () async {
    await signUp();
    expect(auth.awaitingVerification, isTrue);
    expect(service.emailsSent, 1);

    await auth.checkVerified();
    expect(auth.awaitingVerification, isTrue);

    service.verified = true;
    await auth.checkVerified();
    expect(auth.awaitingVerification, isFalse);
  });

  test('logging in or restarting does not skip verification', () async {
    await auth.signIn('a@b.com', 'password1');
    expect(auth.awaitingVerification, isTrue);
    expect(service.emailsSent, 0);

    final restarted = AuthProvider();
    await restarted.init();
    expect(restarted.awaitingVerification, isTrue);

    service.verified = true;
    await restarted.init();
    expect(restarted.awaitingVerification, isFalse);
  });

  test('signup succeeds when only the email could not be sent', () async {
    service.failure = Exception('offline');
    expect(await auth.signUp(fullName: 'A B', email: 'a@b.com', phone: '', city: '', password: 'p'), isTrue);
    expect(auth.awaitingVerification, isTrue);
    expect(auth.error, contains('Resend link'));
  });

  test('starting offline is not a logout, and can be tried again', () async {
    service
      ..verified = true
      ..failure = Exception('No internet.');
    await auth.init();
    expect(auth.initialized, isTrue);
    expect(auth.startError, 'No internet.');

    service.failure = null;
    await auth.init();
    expect(auth.startError, isNull);
    expect(auth.user, isNotNull);
  });

  test('coming back from the email app checks without messages', () async {
    await signUp();
    await auth.checkVerifiedQuietly();
    expect([auth.info, auth.error], [null, null]);

    service.failure = Exception('offline');
    await auth.checkVerifiedQuietly();
    expect(auth.error, isNull);

    service
      ..failure = null
      ..verified = true;
    await auth.checkVerifiedQuietly();
    expect(auth.awaitingVerification, isFalse);
  });
}
