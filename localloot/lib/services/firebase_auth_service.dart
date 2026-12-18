
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import 'auth_service.dart';

class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collection = 'users';
  static const _saveTimeout = Duration(seconds: 20);

  Future<AppUser?> _getAppUser(User? user) async {
    if (user == null) return null;

    final data = await _loadProfile(user.uid);

    return AppUser(
      id: user.uid,
      fullName: (data['fullName'] ?? user.displayName ?? '') as String,
      email: user.email ?? '',
      phone: (data['phone'] ?? '') as String,
      city: (data['city'] ?? '') as String,
      emailVerified: user.emailVerified,
    );
  }

  /// The saved profile. Without internet, the copy on this phone is used, and
  /// only when there is none does this fail.
  Future<Map<String, dynamic>> _loadProfile(String uid) async {
    final document = _firestore.collection(_collection).doc(uid);

    Map<String, dynamic>? saved;
    try {
      saved = (await document.get(const GetOptions(source: Source.cache))).data();
    } on FirebaseException {
      saved = null; // not on this phone yet
    }

    try {
      final fresh = await document
          .get(const GetOptions(source: Source.server))
          .timeout(Duration(seconds: saved == null ? 20 : 4));
      return fresh.data() ?? {};
    } catch (_) {
      if (saved != null) return saved;
      throw Exception(
        'Could not load your account. Check your internet connection and try again.',
      );
    }
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    final user = _auth.currentUser;

    // The email may have been verified in a browser since the last time.
    if (user != null && !user.emailVerified) {
      try {
        await user.reload().timeout(const Duration(seconds: 5));
      } catch (_) {
        // Offline: the verify screen can check again.
      }
    }

    return _getAppUser(_auth.currentUser);
  }

  @override
  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String city,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Account creation failed.');
      }

      // The account exists from here on, and signing up again would say that
      // the email is taken. So a lost connection is not an error: the app asks
      // for the details again (see AppUser.hasProfile).
      var saved = true;
      try {
        // Without internet this would wait for ever.
        await _firestore.collection(_collection).doc(user.uid).set({
          'fullName': fullName.trim(),
          'email': email.trim(),
          'phone': phone,
          'city': city,
          'emailVerified': false,
          'createdAt': FieldValue.serverTimestamp(),
        }).timeout(_saveTimeout);
        await user.updateDisplayName(fullName.trim());
      } on FirebaseAuthException catch (e) {
        debugPrint('The display name was not saved: ${e.code}');
      } catch (e) {
        debugPrint('The profile was not saved at signup: $e');
        saved = false;
      }

      return AppUser(
        id: user.uid,
        fullName: fullName.trim(),
        email: user.email ?? email.trim(),
        phone: saved ? phone : '',
        city: saved ? city : '',
        emailVerified: false,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_authError(e.code));
    }
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final appUser = await _getAppUser(credential.user);

      if (appUser == null) {
        throw Exception('Could not load your account.');
      }

      return appUser;
    } on FirebaseAuthException catch (e) {
      throw Exception(_authError(e.code));
    } on FirebaseException catch (e) {
      throw Exception(_firestoreError(e.code));
    }
  }

  @override
  Future<void> sendVerificationEmail() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        throw Exception('Please log in first.');
      }

      if (!user.emailVerified) {
        await user.sendEmailVerification();
      }
    } on FirebaseAuthException catch (e) {
      throw Exception(_authError(e.code));
    }
  }

  // Forgot Password
  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      final trimmedEmail = email.trim();

      if (trimmedEmail.isEmpty) {
        throw Exception('Please enter your email address.');
      }

      await _auth.sendPasswordResetEmail(
        email: trimmedEmail,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_authError(e.code));
    }
  }

  @override
  Future<AppUser?> refreshUser() async {
    final user = _auth.currentUser;

    if (user == null) return null;

    try {
      await user.reload();
    } on FirebaseAuthException catch (e) {
      throw Exception(_authError(e.code));
    }

    return _getAppUser(_auth.currentUser);
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;

      if (user == null || user.email == null) {
        throw Exception('Please log in first.');
      }

      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: oldPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw Exception(_authError(e.code));
    }
  }

  @override
  Future<AppUser> updateProfile({
    required String fullName,
    required String phone,
    required String city,
  }) async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        throw Exception('Please log in first.');
      }

      await user.updateDisplayName(fullName.trim());

      await _firestore.collection(_collection).doc(user.uid).set({
        'fullName': fullName.trim(),
        'phone': phone,
        'city': city,
      }, SetOptions(merge: true)).timeout(_saveTimeout);

      final updatedUser = await _getAppUser(user);

      if (updatedUser == null) {
        throw Exception('Could not update your profile.');
      }

      return updatedUser;
    } on TimeoutException {
      throw Exception('Could not save. Check your internet connection and try again.');
    } on FirebaseAuthException catch (e) {
      throw Exception(_authError(e.code));
    } on FirebaseException catch (e) {
      throw Exception(_firestoreError(e.code));
    }
  }

  String _authError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Please enter a valid email.';
      case 'weak-password':
        return 'Please choose a stronger password.';
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network connection failed.';
      case 'requires-recent-login':
        return 'Please log in again before this action.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }

  String _firestoreError(String code) {
    switch (code) {
      case 'permission-denied':
        return 'Firestore permission denied. Check your security rules.';
      case 'unavailable':
        return 'Firestore is unavailable. Try again later.';
      default:
        return 'Could not access account data.';
    }
  }
}
