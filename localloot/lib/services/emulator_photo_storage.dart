import 'package:firebase_storage/firebase_storage.dart'; // Imports Firebase file storage
import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint

import 'listing_photo_storage.dart'; // Imports the listing photo storage

/// Listing photos in the Firebase Storage emulator (local_backend.cmd), at
/// listing_photos/{sellerId}/{listingId}/{fileName}. Supabase refuses logins
/// from the emulator, and the local AI function reads photos from here.
class EmulatorPhotoStorage extends ListingPhotoStorage { // Stores photos in the local test storage
  final FirebaseStorage _storage = FirebaseStorage.instance // The Firebase storage
    // The default is 10 minutes, far too long to leave someone waiting offline.
    ..setMaxUploadRetryTime(const Duration(seconds: 30)); // Stops trying after 30 seconds

  @override // Replaces the version from the parent class
  Future<String> uploadOne(String sellerId, String listingId, Uint8List bytes, String type) async { // Uploads one photo
    final name = '${DateTime.now().microsecondsSinceEpoch}.${type == 'image/png' ? 'png' : 'jpg'}'; // A new file name from the current time
    final ref = _storage.ref('listing_photos/$sellerId/$listingId/$name'); // The place where the photo is stored
    try { // Try this; errors are handled below
      await ref.putData(bytes, SettableMetadata(contentType: type)); // Uploads the photo
      return await ref.getDownloadURL(); // Returns the link to the photo
    } on FirebaseException catch (e) { // If this error happens: firebase exception
      throw PhotoUploadException('The local photo storage failed (${e.code}). Is local_backend.cmd running?'); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<void> delete(Iterable<String> urls) async { // Deletes photos
    for (final url in urls) { // Goes through the links
      try { // Try this; errors are handled below
        await _storage.refFromURL(url).delete(); // Deletes this photo
      } catch (e) { // If anything goes wrong
        debugPrint('A listing photo could not be deleted: $e'); // Writes the problem to the log only
      }
    }
  }
}
