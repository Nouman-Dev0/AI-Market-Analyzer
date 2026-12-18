import 'dart:io';

import 'package:flutter/foundation.dart';

/// [toString] is the plain sentence to show, as errorMessage() expects.
class PhotoUploadException implements Exception {
  final String message;
  const PhotoUploadException(this.message);

  @override
  String toString() => message;
}

/// Same limit as supabase/functions/listing-photos, storage.rules and
/// functions/src/photos.ts.
const int kMaxPhotoBytes = 4 * 1024 * 1024;

/// The content type, read from the bytes rather than the file name. Null for
/// anything but JPEG and PNG, the only types the server and the AI accept.
String? photoContentType(Uint8List bytes) {
  bool startsWith(List<int> signature) =>
      bytes.length > signature.length && listEquals(bytes.sublist(0, signature.length), signature);

  if (startsWith(const [0xff, 0xd8, 0xff])) return 'image/jpeg';
  if (startsWith(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) return 'image/png';
  return null;
}

/// Where listing photos are kept. [SupabasePhotoStorage] is the real one;
/// [EmulatorPhotoStorage] is used with the local backend.
abstract class ListingPhotoStorage {
  /// Uploads all [photos] and returns their URLs in the same order. If one
  /// fails, the ones already uploaded are removed again.
  Future<List<String>> upload({
    required String sellerId,
    required String listingId,
    required List<File> photos,
  }) async {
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
        urls.add(await uploadOne(sellerId, listingId, bytes, type));
      }
      return urls;
    } catch (e) {
      await delete(urls);
      if (e is FileSystemException) {
        throw const PhotoUploadException('A photo could not be read. Please add it again.');
      }
      rethrow;
    }
  }

  /// Uploads one checked photo and returns its URL. Throws
  /// [PhotoUploadException]. Names must sort in upload order.
  @protected
  Future<String> uploadOne(String sellerId, String listingId, Uint8List bytes, String type);

  /// Best effort: a leftover file must not make saving or deleting a listing fail.
  Future<void> delete(Iterable<String> urls);
}
