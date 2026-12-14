import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// [toString] is the plain sentence to show, as errorMessage() expects.
class PhotoUploadException implements Exception {
  final String message;
  const PhotoUploadException(this.message);

  @override
  String toString() => message;
}

/// Same limit as storage.rules and functions/src/photos.ts.
const int kMaxPhotoBytes = 4 * 1024 * 1024;

/// The content type, read from the bytes rather than the file name. Null for
/// anything but JPEG and PNG, the only types the rules and the AI accept.
String? photoContentType(Uint8List bytes) {
  bool startsWith(List<int> signature) =>
      bytes.length > signature.length && listEquals(bytes.sublist(0, signature.length), signature);

  if (startsWith(const [0xff, 0xd8, 0xff])) return 'image/jpeg';
  if (startsWith(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) return 'image/png';
  return null;
}

/// Listing photos in Firebase Storage, at
/// listing_photos/{sellerId}/{listingId}/{fileName}. The AI function reads the
/// same folder, so a photo removed from a listing must be deleted here too.
class ListingPhotoStorage {
  final FirebaseStorage _storage = FirebaseStorage.instance
    // The default is 10 minutes, far too long to leave someone waiting offline.
    ..setMaxUploadRetryTime(const Duration(seconds: 30));

  /// Uploads all [photos] and returns their URLs in the same order. If one
  /// fails, the ones already uploaded are removed again.
  Future<List<String>> upload({
    required String sellerId,
    required String listingId,
    required List<File> photos,
  }) async {
    final folder = _storage.ref('listing_photos/$sellerId/$listingId');
    // The AI function takes photos in file name order.
    final batch = DateTime.now().millisecondsSinceEpoch;
    final urls = <String>[];
    try {
      for (final (i, photo) in photos.indexed) {
        final bytes = await photo.readAsBytes();
        final type = photoContentType(bytes);
        if (type == null) {
          throw PhotoUploadException('Photo ${i + 1} is not a JPEG or PNG. Please choose another.');
        }
        if (bytes.length > kMaxPhotoBytes) {
          throw PhotoUploadException('Photo ${i + 1} is larger than 4 MB. Please choose another.');
        }
        final ref = folder.child('${batch}_$i.${type == 'image/png' ? 'png' : 'jpg'}');
        await ref.putData(bytes, SettableMetadata(contentType: type));
        urls.add(await ref.getDownloadURL());
      }
      return urls;
    } catch (e) {
      await delete(urls);
      if (e is FirebaseException) throw PhotoUploadException(_message(e.code));
      if (e is FileSystemException) {
        throw const PhotoUploadException('A photo could not be read. Please add it again.');
      }
      rethrow;
    }
  }

  /// Best effort: a leftover file must not make saving or deleting a listing fail.
  Future<void> delete(Iterable<String> urls) async {
    for (final url in urls) {
      try {
        await _storage.refFromURL(url).delete();
      } catch (e) {
        debugPrint('A listing photo could not be deleted: $e');
      }
    }
  }

  static String _message(String code) => switch (code) {
        'unauthenticated' => 'Please log in to continue.',
        'unauthorized' => 'You are not allowed to upload these photos.',
        'retry-limit-exceeded' =>
          'The photos could not be uploaded. Check your internet connection and try again.',
        'bucket-not-found' || 'project-not-found' || 'object-not-found' =>
          'Photo storage is not set up for this app yet.',
        _ => 'The photos could not be uploaded. Please try again.',
      };
}
