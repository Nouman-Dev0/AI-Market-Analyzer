import 'dart:async'; // Imports timers, futures and timeouts
import 'dart:convert'; // Imports JSON encoding and decoding

import 'package:firebase_auth/firebase_auth.dart'; // Imports Firebase login
import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint
import 'package:http/http.dart' as http; // Imports the HTTP client for web requests (used as "http")

import '../core/constants.dart'; // Imports the constants
import 'listing_photo_storage.dart'; // Imports the listing photo storage

/// Listing photos in Supabase. The app cannot write to the bucket itself: the
/// listing-photos function (see supabase/) checks the Firebase login first.
class SupabasePhotoStorage extends ListingPhotoStorage { // Stores photos in Supabase
  /// The parameters are only replaced in tests.
  SupabasePhotoStorage({http.Client? client, Future<String?> Function()? token}) // Takes a web client and a login, for tests
      : _client = client ?? http.Client(), // Uses the given client, or a new one
        _token = token ?? _firebaseToken; // Uses the given login, or the real one

  final http.Client _client; // Sends web requests
  final Future<String?> Function() _token; // Gives proof of the login

  static final _function = Uri.parse('$kSupabaseUrl/functions/v1/listing-photos'); // The address of the photo function
  static const _publicFolder = '$kSupabaseUrl/storage/v1/object/public/listing-photos/'; // Every photo link starts with this

  static Future<String?> _firebaseToken() async => FirebaseAuth.instance.currentUser?.getIdToken(); // Gets the login token from Firebase

  @override // Replaces the version from the parent class
  Future<String> uploadOne(String sellerId, String listingId, Uint8List bytes, String type) async { // Uploads one photo
    final http.Response response; // The answer of the server
    try { // Try this; errors are handled below
      response = await _client // Sends the request
          .post( // as a POST request
            _function.replace(queryParameters: {'listingId': listingId}), // Adds the id of the listing to the address
            headers: {...await _login(), 'Content-Type': type}, // Sends the login and the photo type
            body: bytes, // The photo that is sent
          )
          // Long enough for a large photo on a slow connection.
          .timeout(const Duration(seconds: 90)); // Waits at most 90 seconds
    } on PhotoUploadException { // If this error happens: photo upload exception
      rethrow; // Passes the same error on to the caller
    } catch (_) { // If anything goes wrong
      throw const PhotoUploadException( // Stops with this error
          'The photos could not be uploaded. Check your internet connection and try again.'); // Message about the connection
    }

    final body = _decode(response.body); // Reads the answer
    final url = body['url']; // The link to the photo
    if (response.statusCode == 200 && url is String && url.startsWith(_publicFolder)) return url; // Returns the link after success
    debugPrint('Photo upload failed: ${response.statusCode} ${body['reason']}'); // Writes the problem to the log
    throw PhotoUploadException(_message(body['reason'])); // Stops with this error
  }

  @override // Replaces the version from the parent class
  Future<void> delete(Iterable<String> urls) async { // Deletes photos
    final paths = [ // The files to delete
      for (final url in urls) // Goes through the links
        if (url.startsWith(_publicFolder)) url.substring(_publicFolder.length), // Keeps only photos stored in Supabase
    ];
    if (paths.isEmpty) return; // Stops when there is nothing to delete
    try { // Try this; errors are handled below
      final response = await _client // Sends the request
          .delete(_function, headers: await _login(), body: jsonEncode({'paths': paths})) // with the list of files
          .timeout(const Duration(seconds: 30)); // Waits at most 30 seconds
      if (response.statusCode != 200) { // When it did not work
        debugPrint('Listing photos could not be deleted: ${response.statusCode}'); // Writes the problem to the log
      }
    } catch (e) { // If anything goes wrong
      debugPrint('Listing photos could not be deleted: $e'); // Writes the problem to the log
    }
  }

  Future<Map<String, String>> _login() async { // Builds the part of the request that proves the login
    final token = await _token(); // Gets the login token
    if (token == null) throw PhotoUploadException(_message('signed-out')); // Stops when nobody is signed in
    return {'Authorization': 'Bearer $token'}; // Returns the login as a header
  }

  static Map<String, dynamic> _decode(String body) { // Reads an answer without failing
    try { // Try this; errors are handled below
      final json = jsonDecode(body); // Turns the text into data
      return json is Map<String, dynamic> ? json : const {}; // Returns the data, or nothing
    } on FormatException { // If this error happens: format exception
      return const {}; // Returns nothing
    }
  }

  /// The reasons are in supabase/functions/listing-photos/handler.ts.
  static String _message(Object? reason) => switch (reason) { // Turns a reason into a sentence
        'signed-out' => 'Please log in again to upload photos.', // Message: not logged in
        'email-not-verified' => 'Please verify your email first. Open Profile and tap Verify email.', // Message: email not verified
        'not-a-photo' => 'One of the photos could not be read. Please choose another.', // Message: not a photo
        'too-large' => 'One of the photos is larger than 4 MB. Please choose another.', // Message: photo is too large
        'too-many-photos' => 'This listing has too many photos. Please remove some first.', // Message: too many photos
        'too-many-listings' => 'You have too many listings. Please delete an old one first.', // Message: too many listings
        _ => 'The photos could not be uploaded. Please try again.', // Message for everything else
      };
}
