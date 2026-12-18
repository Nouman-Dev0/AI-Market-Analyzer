import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import 'listing_photo_storage.dart';

/// Listing photos in Supabase. The app cannot write to the bucket itself: the
/// listing-photos function (see supabase/) checks the Firebase login first.
class SupabasePhotoStorage extends ListingPhotoStorage {
  /// The parameters are only replaced in tests.
  SupabasePhotoStorage({http.Client? client, Future<String?> Function()? token})
      : _client = client ?? http.Client(),
        _token = token ?? _firebaseToken;

  final http.Client _client;
  final Future<String?> Function() _token;

  static final _function = Uri.parse('$kSupabaseUrl/functions/v1/listing-photos');
  static const _publicFolder = '$kSupabaseUrl/storage/v1/object/public/listing-photos/';

  static Future<String?> _firebaseToken() async => FirebaseAuth.instance.currentUser?.getIdToken();

  @override
  Future<String> uploadOne(String sellerId, String listingId, Uint8List bytes, String type) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            _function.replace(queryParameters: {'listingId': listingId}),
            headers: {...await _login(), 'Content-Type': type},
            body: bytes,
          )
          // Long enough for a large photo on a slow connection.
          .timeout(const Duration(seconds: 90));
    } on PhotoUploadException {
      rethrow;
    } catch (_) {
      throw const PhotoUploadException(
          'The photos could not be uploaded. Check your internet connection and try again.');
    }

    final body = _decode(response.body);
    final url = body['url'];
    if (response.statusCode == 200 && url is String && url.startsWith(_publicFolder)) return url;
    debugPrint('Photo upload failed: ${response.statusCode} ${body['reason']}');
    throw PhotoUploadException(_message(body['reason']));
  }

  @override
  Future<void> delete(Iterable<String> urls) async {
    final paths = [
      for (final url in urls)
        if (url.startsWith(_publicFolder)) url.substring(_publicFolder.length),
    ];
    if (paths.isEmpty) return;
    try {
      final response = await _client
          .delete(_function, headers: await _login(), body: jsonEncode({'paths': paths}))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        debugPrint('Listing photos could not be deleted: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Listing photos could not be deleted: $e');
    }
  }

  Future<Map<String, String>> _login() async {
    final token = await _token();
    if (token == null) throw PhotoUploadException(_message('signed-out'));
    return {'Authorization': 'Bearer $token'};
  }

  static Map<String, dynamic> _decode(String body) {
    try {
      final json = jsonDecode(body);
      return json is Map<String, dynamic> ? json : const {};
    } on FormatException {
      return const {};
    }
  }

  /// The reasons are in supabase/functions/listing-photos/handler.ts.
  static String _message(Object? reason) => switch (reason) {
        'signed-out' => 'Please log in again to upload photos.',
        'email-not-verified' => 'Please verify your email first. Open Profile and tap Verify email.',
        'not-a-photo' => 'One of the photos could not be read. Please choose another.',
        'too-large' => 'One of the photos is larger than 4 MB. Please choose another.',
        'too-many-photos' => 'This listing has too many photos. Please remove some first.',
        'too-many-listings' => 'You have too many listings. Please delete an old one first.',
        _ => 'The photos could not be uploaded. Please try again.',
      };
}
