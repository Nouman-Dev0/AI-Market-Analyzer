import 'dart:io'; // Imports files and network errors

import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint

/// [toString] is the plain sentence to show, as errorMessage() expects.
class PhotoUploadException implements Exception { // An error type: photo upload exception
  final String message; // Holds the message (text)
  const PhotoUploadException(this.message); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  String toString() => message; // Shows only the message when printed
}

/// Same limit as supabase/functions/listing-photos, storage.rules and
/// functions/src/photos.ts.
const int kMaxPhotoBytes = 4 * 1024 * 1024; // A photo can be at most 4 MB

/// The content type, read from the bytes rather than the file name. Null for
/// anything but JPEG and PNG, the only types the server and the AI accept.
String? photoContentType(Uint8List bytes) { // Finds out the type of a photo from its content
  bool startsWith(List<int> signature) => // Whether the file starts with these bytes
      bytes.length > signature.length && listEquals(bytes.sublist(0, signature.length), signature); // Compares the first bytes

  if (startsWith(const [0xff, 0xd8, 0xff])) return 'image/jpeg'; // These bytes mean a JPEG photo
  if (startsWith(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) return 'image/png'; // These bytes mean a PNG photo
  return null; // Returns nothing
}

/// Where listing photos are kept. [SupabasePhotoStorage] is the real one;
/// [EmulatorPhotoStorage] is used with the local backend.
abstract class ListingPhotoStorage { // Lists what every listing photo storage must be able to do
  /// Uploads all [photos] and returns their URLs in the same order. If one
  /// fails, the ones already uploaded are removed again.
  Future<List<String>> upload({ // Uploads all photos of a listing
    required String sellerId, // Takes the seller's user id (required)
    required String listingId, // Takes the listing's id (required)
    required List<File> photos, // Takes the photos (required)
  }) async { // Starts the function body
    final urls = <String>[]; // The links of the uploaded photos
    try { // Try this; errors are handled below
      for (final (i, photo) in photos.indexed) { // Goes through the photos with their number
        final bytes = await photo.readAsBytes(); // Reads the file
        final type = photoContentType(bytes); // Finds out the type
        if (type == null) { // When the type is missing
          throw PhotoUploadException('Photo ${i + 1} is not a JPEG or PNG. Please choose another.'); // Stops with this error
        }
        if (bytes.length > kMaxPhotoBytes) { // When the photo is too large
          throw PhotoUploadException('Photo ${i + 1} is larger than 4 MB. Please choose another.'); // Stops with this error
        }
        urls.add(await uploadOne(sellerId, listingId, bytes, type)); // Uploads it and keeps the link
      }
      return urls; // Returns the links
    } catch (e) { // If anything goes wrong
      await delete(urls); // Removes photos that were already uploaded
      if (e is FileSystemException) { // When the file could not be read
        throw const PhotoUploadException('A photo could not be read. Please add it again.'); // Stops with this error
      }
      rethrow; // Passes the same error on to the caller
    }
  }

  /// Uploads one checked photo and returns its URL. Throws
  /// [PhotoUploadException]. Names must sort in upload order.
  @protected // Only for this class and its versions
  Future<String> uploadOne(String sellerId, String listingId, Uint8List bytes, String type); // Uploads one photo; each version does this its own way

  /// Best effort: a leftover file must not make saving or deleting a listing fail.
  Future<void> delete(Iterable<String> urls); // Deletes photos
}
