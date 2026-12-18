
import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint

import '../models/app_user.dart'; // Imports the app user data model
import '../services/auth_service.dart'; // Imports the auth service
import '../services/service_registry.dart'; // Imports the service registry

/// Holds the signed-in user and runs every auth action.
class AuthProvider extends ChangeNotifier { // Shares the auth state with the screens
  AppUser? user; // Holds the signed-in user (may be empty)
  bool initialized = false; // Remembers "initialized"; starts as no
  bool busy = false; // Remembers "busy"; starts as no
  String? error; // Holds the error (text, may be empty)
  String? info; // Holds the info (text, may be empty)

  /// Why the previous session could not be restored, or null. The person is
  /// still logged in then, so the app offers to try again.
  String? startError; // Holds the start error (text, may be empty)

  /// Everyone has to verify their email, also after logging in or restarting.
  bool get awaitingVerification => user != null && !user!.emailVerified; // Signed in, but the email is not verified yet

  AuthService get _svc => ServiceRegistry.auth; // Shortcut to the account service

  /// Restores the previous session.
  Future<void> init() async { // Loads the saved login when the app starts
    startError = null; // Clears the previous start error
    if (initialized) { // When this is a retry
      initialized = false; // Shows the splash screen again
      notifyListeners(); // Tells the screens to redraw
    }

    try { // Try this; errors are handled below
      user = await _svc.getCurrentUser(); // Gets the person who is still logged in
    } catch (e) { // If anything goes wrong
      user = null; // Nobody is signed in now
      startError = errorMessage(e); // Keeps the reason so the user can retry
    }

    initialized = true; // The check is done
    notifyListeners(); // Tells the screens to redraw
  }

  void clearMessages() { // Removes old messages from the screen
    error = null; // Clears the error
    info = null; // Clears the info
    notifyListeners(); // Tells the screens to redraw
  }

  String errorMessage(Object e) { // Turns an error into a readable sentence
    return e.toString().replaceFirst('Exception: ', ''); // Removes the word "Exception: "
  }

  Future<bool> _run(Future<void> Function() action) async { // Runs an action with the busy flag and error handling
    busy = true; // Switches on: busy
    error = null; // Clears the error
    info = null; // Clears the info
    notifyListeners(); // Tells the screens to redraw

    try { // Try this; errors are handled below
      await action(); // Does the actual work
      return true; // Returns yes
    } catch (e) { // If anything goes wrong
      error = errorMessage(e); // Keeps a readable error to show
      return false; // Returns no
    } finally { // Always runs, after success or failure
      busy = false; // Switches off: busy
      notifyListeners(); // Tells the screens to redraw
    }
  }

  Future<bool> signUp({ // Creates a new account
    required String fullName, // Takes the person's full name (required)
    required String email, // Takes the email address (required)
    required String phone, // Takes the phone number (required)
    required String city, // Takes the city (required)
    required String password, // Takes the password (required)
  }) { // Starts the function body
    return _run(() async { // Runs this with the busy flag and error handling
      user = await _svc.signUp( // Asks the service to create the account
        fullName: fullName, // Passes on the person's full name
        email: email, // Passes on the email address
        phone: phone, // Passes on the phone number
        city: city, // Passes on the city
        password: password, // Passes on the password
      );

      // The account exists now, so this must not look like a failed signup.
      try { // Try this; errors are handled below
        await _svc.sendVerificationEmail(); // Sends the verification link
      } catch (_) { // If anything goes wrong
        error = 'Your account is ready, but the email could not be sent. Tap Resend link.'; // The account is fine, so only the email is mentioned
      }
    });
  }

  Future<bool> signIn(String email, String password) { // Logs a person in
    return _run(() async { // Runs this with the busy flag and error handling
      user = await _svc.signIn( // Asks the service to log in
        email: email, // Passes on the email address
        password: password, // Passes on the password
      );
    });
  }

  /// Sends Firebase password reset email.
  Future<bool> sendPasswordResetEmail(String email) { // Sends a link to choose a new password
    return _run(() async { // Runs this with the busy flag and error handling
      await _svc.sendPasswordResetEmail(email); // Asks the service to send it

      info = 'Password reset email sent. Check your inbox and spam folder.'; // Tells the user where to look
    });
  }

  Future<bool> resendVerification() { // Sends the verification link again
    return _run(() async { // Runs this with the busy flag and error handling
      await _svc.sendVerificationEmail(); // Sends the verification link

      info = 'Verification link sent. Check your inbox and spam folder.'; // Tells the user where to look
    });
  }

  Future<bool> checkVerified() { // Checks whether the email is verified now
    return _run(() async { // Runs this with the busy flag and error handling
      final fresh = await _svc.refreshUser(); // Loads the account again

      user = fresh; // Keeps the updated account

      if (fresh != null && !fresh.emailVerified) { // When it is still not verified
        info = 'Not verified yet. Tap the link in your email first, then try again.'; // Tells the user what to do
      }
    });
  }

  /// For when the person comes back from their email app. Says nothing if the
  /// email is not verified yet or there is no internet.
  Future<void> checkVerifiedQuietly() async { // The same check, without showing messages
    if (busy || !awaitingVerification) return; // Nothing to do when busy or already verified
    try { // Try this; errors are handled below
      final fresh = await _svc.refreshUser(); // Loads the account again
      if (fresh == null || fresh.id != user?.id) return; // Stops if the account changed meanwhile
      user = fresh; // Keeps the updated account
      notifyListeners(); // Tells the screens to redraw
    } catch (_) {} // Ignores errors; the button can be used instead
  }

  Future<bool> signOut() { // Logs the person out
    return _run(() async { // Runs this with the busy flag and error handling
      await _svc.signOut(); // Asks the service to log out

      user = null; // Nobody is signed in now
      startError = null; // Clears the previous start error
    });
  }

  Future<bool> changePassword( // Changes the password
    String oldPassword, // Takes the current password
    String newPassword, // Takes the new password
  ) { // Starts the function body
    return _run(() async { // Runs this with the busy flag and error handling
      await _svc.changePassword( // Asks the service to change it
        oldPassword: oldPassword, // Passes on the current password
        newPassword: newPassword, // Passes on the new password
      );

      info = 'Password changed.'; // Message after success
    });
  }

  Future<bool> updateProfile({ // Saves a new name, phone and city
    required String fullName, // Takes the person's full name (required)
    required String phone, // Takes the phone number (required)
    required String city, // Takes the city (required)
  }) { // Starts the function body
    return _run(() async { // Runs this with the busy flag and error handling
      // First, so that buyers never keep getting an old number.
      await ServiceRegistry.contacts.saveMine(phone); // Saves the private phone number first

      user = await _svc.updateProfile( // Saves the profile and keeps the result
        fullName: fullName, // Passes on the person's full name
        phone: phone, // Passes on the phone number
        city: city, // Passes on the city
      );

      info = 'Profile updated.'; // Message after success
    });
  }
}
