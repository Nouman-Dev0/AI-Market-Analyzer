import 'dart:convert'; // Imports JSON encoding and decoding

import 'package:firebase_auth/firebase_auth.dart'; // Imports Firebase login

import 'verified_user.dart'; // Imports the verified user

/// The login to send to a Supabase function, or null when signed out. The
/// function itself refuses an email that is not verified.
Future<String?> verifiedToken() async { // Gets proof of the login, with the newest email status
  final user = FirebaseAuth.instance.currentUser; // The signed-in user
  if (user == null) return null; // Stops when the signed-in user is missing
  await confirmEmailVerified(user); // Makes sure the login is up to date
  return user.getIdToken(); // Returns the login token
}

/// The "reason" in a function's error answer, or null if there is none.
Object? reasonFrom(String body) { // Reads the reason from an error answer
  try { // Try this; errors are handled below
    final json = jsonDecode(body); // Turns the text into data
    return json is Map ? json['reason'] : null; // Returns the reason, if there is one
  } on FormatException { // If this error happens: format exception
    return null; // Returns nothing
  }
}
