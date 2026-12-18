
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/service_registry.dart';

/// Holds the signed-in user and runs every auth action.
class AuthProvider extends ChangeNotifier {
  AppUser? user;
  bool initialized = false;
  bool busy = false;
  String? error;
  String? info;

  /// Why the previous session could not be restored, or null. The person is
  /// still logged in then, so the app offers to try again.
  String? startError;

  /// Everyone has to verify their email, also after logging in or restarting.
  bool get awaitingVerification => user != null && !user!.emailVerified;

  AuthService get _svc => ServiceRegistry.auth;

  /// Restores the previous session.
  Future<void> init() async {
    startError = null;
    if (initialized) {
      initialized = false;
      notifyListeners();
    }

    try {
      user = await _svc.getCurrentUser();
    } catch (e) {
      user = null;
      startError = errorMessage(e);
    }

    initialized = true;
    notifyListeners();
  }

  void clearMessages() {
    error = null;
    info = null;
    notifyListeners();
  }

  String errorMessage(Object e) {
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<bool> _run(Future<void> Function() action) async {
    busy = true;
    error = null;
    info = null;
    notifyListeners();

    try {
      await action();
      return true;
    } catch (e) {
      error = errorMessage(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String city,
    required String password,
  }) {
    return _run(() async {
      user = await _svc.signUp(
        fullName: fullName,
        email: email,
        phone: phone,
        city: city,
        password: password,
      );

      // The account exists now, so this must not look like a failed signup.
      try {
        await _svc.sendVerificationEmail();
      } catch (_) {
        error = 'Your account is ready, but the email could not be sent. Tap Resend link.';
      }
    });
  }

  Future<bool> signIn(String email, String password) {
    return _run(() async {
      user = await _svc.signIn(
        email: email,
        password: password,
      );
    });
  }

  /// Sends Firebase password reset email.
  Future<bool> sendPasswordResetEmail(String email) {
    return _run(() async {
      await _svc.sendPasswordResetEmail(email);

      info = 'Password reset email sent. Check your inbox and spam folder.';
    });
  }

  Future<bool> resendVerification() {
    return _run(() async {
      await _svc.sendVerificationEmail();

      info = 'Verification link sent. Check your inbox and spam folder.';
    });
  }

  Future<bool> checkVerified() {
    return _run(() async {
      final fresh = await _svc.refreshUser();

      user = fresh;

      if (fresh != null && !fresh.emailVerified) {
        info = 'Not verified yet. Tap the link in your email first, then try again.';
      }
    });
  }

  /// For when the person comes back from their email app. Says nothing if the
  /// email is not verified yet or there is no internet.
  Future<void> checkVerifiedQuietly() async {
    if (busy || !awaitingVerification) return;
    try {
      final fresh = await _svc.refreshUser();
      if (fresh == null || fresh.id != user?.id) return;
      user = fresh;
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> signOut() {
    return _run(() async {
      await _svc.signOut();

      user = null;
      startError = null;
    });
  }

  Future<bool> changePassword(
    String oldPassword,
    String newPassword,
  ) {
    return _run(() async {
      await _svc.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );

      info = 'Password changed.';
    });
  }

  Future<bool> updateProfile({
    required String fullName,
    required String phone,
    required String city,
  }) {
    return _run(() async {
      // First, so that buyers never keep getting an old number.
      await ServiceRegistry.contacts.saveMine(phone);

      user = await _svc.updateProfile(
        fullName: fullName,
        phone: phone,
        city: city,
      );

      info = 'Profile updated.';
    });
  }
}
