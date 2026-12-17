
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

  bool awaitingVerification = false;

  AuthService get _svc => ServiceRegistry.auth;

  /// Restores the previous session.
  Future<void> init() async {
    try {
      user = await _svc.getCurrentUser();
    } catch (_) {
      user = null;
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

      awaitingVerification = true;
      await _svc.sendVerificationEmail();
    });
  }

  Future<bool> signIn(String email, String password) {
    return _run(() async {
      user = await _svc.signIn(
        email: email,
        password: password,
      );

      awaitingVerification = false;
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

      if (fresh == null || fresh.emailVerified) {
        awaitingVerification = false;
      }

      if (fresh != null && !fresh.emailVerified) {
        info = 'Not verified yet. Tap the link in your email first, then try again.';
      }
    });
  }

  Future<bool> signOut() {
    return _run(() async {
      await _svc.signOut();

      user = null;
      awaitingVerification = false;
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
