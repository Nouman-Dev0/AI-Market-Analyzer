import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'listing_photo_storage.dart';

/// Listing photos in the Firebase Storage emulator (local_backend.cmd), at
/// listing_photos/{sellerId}/{listingId}/{fileName}. Supabase refuses logins
/// from the emulator, and the local AI function reads photos from here.
class EmulatorPhotoStorage extends ListingPhotoStorage {
  final FirebaseStorage _storage = FirebaseStorage.instance
    // The default is 10 minutes, far too long to leave someone waiting offline.
    ..setMaxUploadRetryTime(const Duration(seconds: 30));

  @override
  Future<String> uploadOne(String sellerId, String listingId, Uint8List bytes, String type) async {
    final name = '${DateTime.now().microsecondsSinceEpoch}.${type == 'image/png' ? 'png' : 'jpg'}';
    final ref = _storage.ref('listing_photos/$sellerId/$listingId/$name');
    try {
      await ref.putData(bytes, SettableMetadata(contentType: type));
      return await ref.getDownloadURL();
    } on FirebaseException catch (e) {
      throw PhotoUploadException('The local photo storage failed (${e.code}). Is local_backend.cmd running?');
    }
  }

  @override
  Future<void> delete(Iterable<String> urls) async {
    for (final url in urls) {
      try {
        await _storage.refFromURL(url).delete();
      } catch (e) {
        debugPrint('A listing photo could not be deleted: $e');
      }
    }
  }
}
