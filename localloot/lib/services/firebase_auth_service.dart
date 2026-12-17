
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import 'auth_service.dart';

class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collection = 'users';

  Future<AppUser?> _getAppUser(User? user) async {
    if (user == null) return null;

    final document = await _firestore
        .collection(_collection)
        .doc(user.uid)
        .get();

    final data = document.data() ?? {};

    return AppUser(
      id: user.uid,
      fullName: (data['fullName'] ?? user.displayName ?? '') as String,
      email: user.email ?? '',
      phone: (data['phone'] ?? '') as String,
      city: (data['city'] ?? '') as String,
      emailVerified: user.emailVerified,
    );
  }

  @override
  Future<AppUser?> getCurrentUser() async {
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

      await user.updateDisplayName(fullName.trim());

      await _firestore.collection(_collection).doc(user.uid).set({
        'fullName': fullName.trim(),
        'email': email.trim(),
        'phone': phone,
        'city': city,
        'emailVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await user.reload();

      final appUser = await _getAppUser(_auth.currentUser);

      if (appUser == null) {
        throw Exception('Could not load the new account.');
      }

      return appUser;
    } on FirebaseAuthException catch (e) {
      throw Exception(_authError(e.code));
    } on FirebaseException catch (e) {
      throw Exception(_firestoreError(e.code));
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

    await user.reload();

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
      }, SetOptions(merge: true));

      final updatedUser = await _getAppUser(user);

      if (updatedUser == null) {
        throw Exception('Could not update your profile.');
      }

      return updatedUser;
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
