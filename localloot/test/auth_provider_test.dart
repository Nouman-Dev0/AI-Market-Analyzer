import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/models/app_user.dart';
import 'package:localloot/providers/auth_provider.dart';
import 'package:localloot/services/auth_service.dart';
import 'package:localloot/services/service_registry.dart';

class _FakeAuth implements AuthService {
  bool verified = false;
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
  Future<AppUser?> refreshUser() async => _user;

  @override
  Future<void> sendVerificationEmail() async => emailsSent++;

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

  test('login never asks for verification, even when unverified', () async {
    await signUp();
    await auth.signOut();
    expect(auth.awaitingVerification, isFalse);

    await auth.signIn('a@b.com', 'password1');
    expect(auth.user, isNotNull);
    expect(auth.awaitingVerification, isFalse);
    expect(service.emailsSent, 1);
  });
}
