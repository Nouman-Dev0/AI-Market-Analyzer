
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

/// Handles payment receipt uploads for LocalLoot orders.
class OrderReceiptStorage {
  OrderReceiptStorage()
      : _storage = FirebaseStorage.instance;

  final FirebaseStorage _storage;

  /// Uploads a receipt and returns its download URL.
  Future<String> upload({
    required String buyerId,
    required String orderId,
    required File file,
  }) async {
    if (buyerId.trim().isEmpty || orderId.trim().isEmpty) {
      throw Exception('Invalid receipt upload information.');
    }

    if (!await file.exists()) {
      throw Exception('Receipt file could not be found. Please select it again.');
    }

    final fileName =
        'receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final reference = _storage
        .ref()
        .child('order_receipts')
        .child(buyerId)
        .child(orderId)
        .child(fileName);

    try {
      await reference.putFile(
        file,
        SettableMetadata(
          contentType: 'image/jpeg',
          customMetadata: {
            'buyerId': buyerId,
            'orderId': orderId,
          },
        ),
      );

      return await reference.getDownloadURL();
    } on FirebaseException catch (e) {
      throw Exception(_getErrorMessage(e.code));
    }
  }

  /// Deletes a receipt using its Firebase download URL.
  Future<void> deleteByUrl(String url) async {
    if (url.trim().isEmpty) return;

    try {
      await FirebaseStorage.instance.refFromURL(url).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') {
        rethrow;
      }
    }
  }

  String _getErrorMessage(String code) {
    switch (code) {
      case 'unauthenticated':
        return 'Please log in before uploading a receipt.';

      case 'unauthorized':
        return 'You are not allowed to upload this receipt.';

      case 'retry-limit-exceeded':
        return 'Upload failed. Check your internet connection and try again.';

      case 'object-not-found':
      case 'bucket-not-found':
      case 'project-not-found':
        return 'Firebase Storage is not configured correctly.';

      default:
        return 'Receipt upload failed. Please try again.';
    }
  }
}
