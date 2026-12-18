import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import 'gemini_service.dart';
import 'supabase_functions.dart';

/// Calls the analyze-listing function (see supabase/), for [GeminiService].
/// The parameters are only replaced in tests.
AnalyzeListingCall supabaseAnalysis({http.Client? client, Future<String?> Function()? token}) {
  final httpClient = client ?? http.Client();
  final getToken = token ?? verifiedToken;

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

    final reason = reasonFrom(text);
    debugPrint('AI analysis failed: ${response.statusCode} $reason');
    throw GeminiService.fromReason(reason) ?? GeminiService.fromReason('server-error')!;
  };
}
