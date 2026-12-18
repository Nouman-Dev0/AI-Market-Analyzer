
import 'dart:io'; // Imports files and network errors

import 'package:firebase_storage/firebase_storage.dart'; // Imports Firebase file storage

/// Handles payment receipt uploads for LocalLoot orders.
class OrderReceiptStorage { // Defines the type "order receipt storage"
  OrderReceiptStorage() // Creates the storage helper
      : _storage = FirebaseStorage.instance; // Uses Firebase Storage

  final FirebaseStorage _storage; // The Firebase file storage

  /// Uploads a receipt and returns its download URL.
  Future<String> upload({ // Uploads a receipt
    required String buyerId, // Takes the buyer's user id (required)
    required String orderId, // Takes the order's id (required)
    required File file, // Takes the file (required)
  }) async { // Starts the function body
    if (buyerId.trim().isEmpty || orderId.trim().isEmpty) { // Both ids are needed
      throw Exception('Invalid receipt upload information.'); // Stops with this error
    }

    if (!await file.exists()) { // When the file is missing
      throw Exception('Receipt file could not be found. Please select it again.'); // Stops with this error
    }

    final fileName = // The name of the new file
        'receipt_${DateTime.now().millisecondsSinceEpoch}.jpg'; // Made from the current time

    final reference = _storage // The place where it is stored
        .ref() // Starts at the top folder
        .child('order_receipts') // Inside "order_receipts"
        .child(buyerId) // Inside "buyerId"
        .child(orderId) // Inside "orderId"
        .child(fileName); // The name of the file

    try { // Try this; errors are handled below
      await reference.putFile( // Uploads the file
        file, // The file to upload
        SettableMetadata( // Information about the file
          contentType: 'image/jpeg', // Content type: 'image/jpeg'
          customMetadata: { // Extra information
            'buyerId': buyerId, // Passes on the buyer's user id
            'orderId': orderId, // Passes on the order's id
          },
        ),
      );

      return await reference.getDownloadURL(); // Returns the link to the file
    } on FirebaseException catch (e) { // If this error happens: firebase exception
      throw Exception(_getErrorMessage(e.code)); // Stops with this error
    }
  }

  /// Deletes a receipt using its Firebase download URL.
  Future<void> deleteByUrl(String url) async { // Deletes a receipt
    if (url.trim().isEmpty) return; // Stops when there is no link

    try { // Try this; errors are handled below
      await FirebaseStorage.instance.refFromURL(url).delete(); // Deletes the file
    } on FirebaseException catch (e) { // If this error happens: firebase exception
      if (e.code != 'object-not-found') { // A missing file is not a problem
        rethrow; // Passes the same error on to the caller
      }
    }
  }

  String _getErrorMessage(String code) { // Turns an error code into a sentence
    switch (code) { // Checks which error it is
      case 'unauthenticated': // When it is "unauthenticated"
        return 'Please log in before uploading a receipt.'; // The message for this case

      case 'unauthorized': // When it is "unauthorized"
        return 'You are not allowed to upload this receipt.'; // The message for this case

      case 'retry-limit-exceeded': // When it is "retry-limit-exceeded"
        return 'Upload failed. Check your internet connection and try again.'; // The message for this case

      case 'object-not-found': // When it is "object-not-found"
      case 'bucket-not-found': // When it is "bucket-not-found"
      case 'project-not-found': // When it is "project-not-found"
        return 'Firebase Storage is not configured correctly.'; // The message for this case

      default: // Any other platform
        return 'Receipt upload failed. Please try again.'; // The message for this case
    }
  }
}
