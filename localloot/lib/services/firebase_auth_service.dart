
import 'dart:async'; // Imports timers, futures and timeouts

import 'package:firebase_auth/firebase_auth.dart'; // Imports Firebase login
import 'package:cloud_firestore/cloud_firestore.dart'; // Imports the Firestore database
import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint

import '../models/app_user.dart'; // Imports the app user data model
import 'auth_service.dart'; // Imports the auth service

class FirebaseAuthService implements AuthService { // One version of the auth service
  final FirebaseAuth _auth = FirebaseAuth.instance; // The Firebase login tool
  final FirebaseFirestore _firestore = FirebaseFirestore.instance; // The Firestore database

  static const String _collection = 'users'; // The collection with the profiles
  static const _saveTimeout = Duration(seconds: 20); // Longest time to wait for saving

  Future<AppUser?> _getAppUser(User? user) async { // Combines the login and the profile
    if (user == null) return null; // Stops when the signed-in user is missing

    final data = await _loadProfile(user.uid); // Loads the profile

    return AppUser( // Returns the new user object
      id: user.uid, // Sets the unique id
      fullName: (data['fullName'] ?? user.displayName ?? '') as String, // Sets the person's full name
      email: user.email ?? '', // Sets the email address
      phone: (data['phone'] ?? '') as String, // Sets the phone number
      city: (data['city'] ?? '') as String, // Sets the city
      emailVerified: user.emailVerified, // Sets whether the email is verified
    );
  }

  /// The saved profile. Without internet, the copy on this phone is used, and
  /// only when there is none does this fail.
  Future<Map<String, dynamic>> _loadProfile(String uid) async { // Gets the profile, also without internet
    final document = _firestore.collection(_collection).doc(uid); // The profile document of this person

    Map<String, dynamic>? saved; // Holds the saved (may be empty)
    try { // Try this; errors are handled below
      saved = (await document.get(const GetOptions(source: Source.cache))).data(); // Looks for a copy on this phone first
    } on FirebaseException { // If this error happens: firebase exception
      saved = null; // not on this phone yet
    }

    try { // Try this; errors are handled below
      final fresh = await document // Then asks for the newest version
          .get(const GetOptions(source: Source.server)) // Only the server's answer counts here
          .timeout(Duration(seconds: saved == null ? 20 : 4)); // Waits less when there is a copy
      return fresh.data() ?? {}; // The profile, or empty when there is none
    } catch (_) { // If anything goes wrong
      if (saved != null) return saved; // Uses the copy when offline
      throw Exception( // Stops with the error below
        'Could not load your account. Check your internet connection and try again.', // Tells the user what to do
      );
    }
  }

  @override // Replaces the version from the parent class
  Future<AppUser?> getCurrentUser() async { // Gets the person who is logged in
    final user = _auth.currentUser; // The current Firebase login

    // The email may have been verified in a browser since the last time.
    if (user != null && !user.emailVerified) { // Logged in, but not verified
      try { // Try this; errors are handled below
        await user.reload().timeout(const Duration(seconds: 5)); // Checks again, for at most 5 seconds
      } catch (_) { // If anything goes wrong
        // Offline: the verify screen can check again.
      }
    }

    return _getAppUser(_auth.currentUser); // Returns the user with the profile
  }

  @override // Replaces the version from the parent class
  Future<AppUser> signUp({ // Creates an account
    required String fullName, // Takes the person's full name (required)
    required String email, // Takes the email address (required)
    required String phone, // Takes the phone number (required)
    required String city, // Takes the city (required)
    required String password, // Takes the password (required)
  }) async { // Starts the function body
    try { // Try this; errors are handled below
      final credential = await _auth.createUserWithEmailAndPassword( // Creates the login in Firebase
        email: email.trim(), // Sets the email address
        password: password, // Passes on the password
      );

      final user = credential.user; // The new login

      if (user == null) { // When the signed-in user is missing
        throw Exception('Account creation failed.'); // Stops with this error
      }

      // The account exists from here on, and signing up again would say that
      // the email is taken. So a lost connection is not an error: the app asks
      // for the details again (see AppUser.hasProfile).
      var saved = true; // Whether the profile was saved
      try { // Try this; errors are handled below
        // Without internet this would wait for ever.
        await _firestore.collection(_collection).doc(user.uid).set({ // Saves the profile
          'fullName': fullName.trim(), // Sets the person's full name
          'email': email.trim(), // Sets the email address
          'phone': phone, // Passes on the phone number
          'city': city, // Passes on the city
          'emailVerified': false, // Whether the email is verified: no
          'createdAt': FieldValue.serverTimestamp(), // Sets when it was created
        }).timeout(_saveTimeout); // Stops waiting after a while
        await user.updateDisplayName(fullName.trim()); // Saves the name in the login too
      } on FirebaseAuthException catch (e) { // If this error happens: firebase auth exception
        debugPrint('The display name was not saved: ${e.code}'); // Not important, so only logged
      } catch (e) { // If anything goes wrong
        debugPrint('The profile was not saved at signup: $e'); // Logged; the app asks for the details later
        saved = false; // Switches off: saved
      }

      return AppUser( // Returns the new user object
        id: user.uid, // Sets the unique id
        fullName: fullName.trim(), // Sets the person's full name
        email: user.email ?? email.trim(), // Sets the email address
        phone: saved ? phone : '', // Sets the phone number
        city: saved ? city : '', // Sets the city
        emailVerified: false, // Whether the email is verified: no
      );
    } on FirebaseAuthException catch (e) { // If this error happens: firebase auth exception
      throw Exception(_authError(e.code)); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<AppUser> signIn({ // Logs in
    required String email, // Takes the email address (required)
    required String password, // Takes the password (required)
  }) async { // Starts the function body
    try { // Try this; errors are handled below
      final credential = await _auth.signInWithEmailAndPassword( // Logs in with Firebase
        email: email.trim(), // Sets the email address
        password: password, // Passes on the password
      );

      final appUser = await _getAppUser(credential.user); // Loads the profile too

      if (appUser == null) { // When the app user is missing
        throw Exception('Could not load your account.'); // Stops with this error
      }

      return appUser; // Returns the user
    } on FirebaseAuthException catch (e) { // If this error happens: firebase auth exception
      throw Exception(_authError(e.code)); // Stops with this error
    } on FirebaseException catch (e) { // If this error happens: firebase exception
      throw Exception(_firestoreError(e.code)); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<void> sendVerificationEmail() async { // Sends the verification link
    try { // Try this; errors are handled below
      final user = _auth.currentUser; // The current Firebase login

      if (user == null) { // When the signed-in user is missing
        throw Exception('Please log in first.'); // Stops with this error
      }

      if (!user.emailVerified) { // Only when it is still needed
        await user.sendEmailVerification(); // Sends the email
      }
    } on FirebaseAuthException catch (e) { // If this error happens: firebase auth exception
      throw Exception(_authError(e.code)); // Stops with this error
    }
  }

  // Forgot Password
  @override // Replaces the version from the parent class
  Future<void> sendPasswordResetEmail(String email) async { // Sends the password reset link
    try { // Try this; errors are handled below
      final trimmedEmail = email.trim(); // The email without extra spaces

      if (trimmedEmail.isEmpty) { // When no email was typed
        throw Exception('Please enter your email address.'); // Stops with this error
      }

      await _auth.sendPasswordResetEmail( // Asks Firebase to send the email
        email: trimmedEmail, // Sets the email address
      );
    } on FirebaseAuthException catch (e) { // If this error happens: firebase auth exception
      throw Exception(_authError(e.code)); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<AppUser?> refreshUser() async { // Loads the account again
    final user = _auth.currentUser; // The current Firebase login

    if (user == null) return null; // Stops when the signed-in user is missing

    try { // Try this; errors are handled below
      await user.reload(); // Gets the newest login data
    } on FirebaseAuthException catch (e) { // If this error happens: firebase auth exception
      throw Exception(_authError(e.code)); // Stops with this error
    }

    return _getAppUser(_auth.currentUser); // Returns the user with the profile
  }

  @override // Replaces the version from the parent class
  Future<void> signOut() async { // Logs out
    await _auth.signOut(); // Ends the Firebase login
  }

  @override // Replaces the version from the parent class
  Future<void> changePassword({ // Changes the password
    required String oldPassword, // Takes the current password (required)
    required String newPassword, // Takes the new password (required)
  }) async { // Starts the function body
    try { // Try this; errors are handled below
      final user = _auth.currentUser; // The current Firebase login

      if (user == null || user.email == null) { // When nobody is logged in
        throw Exception('Please log in first.'); // Stops with this error
      }

      final credential = EmailAuthProvider.credential( // Prepares a check of the old password
        email: user.email!, // Sets the email address
        password: oldPassword, // Sets the password
      );

      await user.reauthenticateWithCredential(credential); // Checks the old password
      await user.updatePassword(newPassword); // Saves the new password
    } on FirebaseAuthException catch (e) { // If this error happens: firebase auth exception
      throw Exception(_authError(e.code)); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<AppUser> updateProfile({ // Saves the profile
    required String fullName, // Takes the person's full name (required)
    required String phone, // Takes the phone number (required)
    required String city, // Takes the city (required)
  }) async { // Starts the function body
    try { // Try this; errors are handled below
      final user = _auth.currentUser; // The current Firebase login

      if (user == null) { // When the signed-in user is missing
        throw Exception('Please log in first.'); // Stops with this error
      }

      await user.updateDisplayName(fullName.trim()); // Saves the name in the login too

      await _firestore.collection(_collection).doc(user.uid).set({ // Saves the profile
        'fullName': fullName.trim(), // Sets the person's full name
        'phone': phone, // Passes on the phone number
        'city': city, // Passes on the city
      }, SetOptions(merge: true)).timeout(_saveTimeout); // Keeps the other fields; stops waiting after a while

      final updatedUser = await _getAppUser(user); // Loads the changed profile

      if (updatedUser == null) { // When the updated user is missing
        throw Exception('Could not update your profile.'); // Stops with this error
      }

      return updatedUser; // Returns the changed user
    } on TimeoutException { // If this error happens: timeout exception
      throw Exception('Could not save. Check your internet connection and try again.'); // Stops with this error
    } on FirebaseAuthException catch (e) { // If this error happens: firebase auth exception
      throw Exception(_authError(e.code)); // Stops with this error
    } on FirebaseException catch (e) { // If this error happens: firebase exception
      throw Exception(_firestoreError(e.code)); // Stops with this error
    }
  }

  String _authError(String code) { // Turns a login error code into a sentence
    switch (code) { // Checks which error it is
      case 'email-already-in-use': // When it is "email-already-in-use"
        return 'This email is already registered.'; // The message for this case
      case 'invalid-email': // When it is "invalid-email"
        return 'Please enter a valid email.'; // The message for this case
      case 'weak-password': // When it is "weak-password"
        return 'Please choose a stronger password.'; // The message for this case
      case 'user-not-found': // When it is "user-not-found"
        return 'No account found with this email address.'; // The message for this case
      case 'wrong-password': // When it is "wrong-password"
      case 'invalid-credential': // When it is "invalid-credential"
        return 'Incorrect email or password.'; // The message for this case
      case 'user-disabled': // When it is "user-disabled"
        return 'This account has been disabled.'; // The message for this case
      case 'too-many-requests': // When it is "too-many-requests"
        return 'Too many attempts. Please try again later.'; // The message for this case
      case 'network-request-failed': // When it is "network-request-failed"
        return 'Network connection failed.'; // The message for this case
      case 'requires-recent-login': // When it is "requires-recent-login"
        return 'Please log in again before this action.'; // The message for this case
      default: // Any other platform
        return 'Authentication failed. Please try again.'; // The message for this case
    }
  }

  String _firestoreError(String code) { // Turns a database error code into a sentence
    switch (code) { // Checks which error it is
      case 'permission-denied': // When it is "permission-denied"
        return 'Firestore permission denied. Check your security rules.'; // The message for this case
      case 'unavailable': // When it is "unavailable"
        return 'Firestore is unavailable. Try again later.'; // The message for this case
      default: // Any other platform
        return 'Could not access account data.'; // The message for this case
    }
  }
}
