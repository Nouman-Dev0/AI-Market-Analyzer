import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';

import 'verified_user.dart';

/// The login to send to a Supabase function, or null when signed out. The
/// function itself refuses an email that is not verified.
Future<String?> verifiedToken() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return null;
  await confirmEmailVerified(user);
  return user.getIdToken();
}

/// The "reason" in a function's error answer, or null if there is none.
Object? reasonFrom(String body) {
  try {
    final json = jsonDecode(body);
    return json is Map ? json['reason'] : null;
  } on FormatException {
    return null;
  }
}
