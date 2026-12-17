import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import 'gemini_service.dart';
import 'verified_user.dart';

/// Calls the analyze-listing function (see supabase/), for [GeminiService].
/// The parameters are only replaced in tests.
AnalyzeListingCall supabaseAnalysis({http.Client? client, Future<String?> Function()? token}) {
  final httpClient = client ?? http.Client();
  final getToken = token ?? _verifiedToken;

  return (listingId) async {
    final login = await getToken();
    if (login == null) throw GeminiService.fromReason('signed-out')!;

    final response = await httpClient
        .post(
          Uri.parse('$kSupabaseUrl/functions/v1/analyze-listing'),
          headers: {'Authorization': 'Bearer $login', 'Content-Type': 'application/json'},
          body: jsonEncode({'listingId': listingId}),
        )
        // Longer than the function waits for Gemini.
        .timeout(const Duration(seconds: 75));

    // Not response.body: without a charset that would not read it as UTF-8.
    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (response.statusCode == 200) return jsonDecode(text);

    final reason = _reason(text);
    debugPrint('AI analysis failed: ${response.statusCode} $reason');
    throw GeminiService.fromReason(reason) ?? GeminiService.fromReason('server-error')!;
  };
}

Future<String?> _verifiedToken() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return null;
  // If it is not verified, the function refuses the call with that reason.
  await confirmEmailVerified(user);
  return user.getIdToken();
}

Object? _reason(String body) {
  try {
    final json = jsonDecode(body);
    return json is Map ? json['reason'] : null;
  } on FormatException {
    return null;
  }
}
