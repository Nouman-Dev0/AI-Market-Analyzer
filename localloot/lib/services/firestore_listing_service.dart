
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/listing.dart';
import 'listing_photo_storage.dart';
import 'listing_service.dart';
import 'verified_user.dart';

/// A listing as stored in Firestore. createdAt is a server timestamp, or
/// milliseconds in listings posted by older versions of the app.
Listing listingFromFirestore(Map<String, dynamic> data, String id) {
  final createdAt = data['createdAt'];

  return Listing.fromMap({
    ...data,
    if (createdAt is Timestamp) 'createdAt': createdAt.millisecondsSinceEpoch,
  }, id);
}

/// Null for a damaged listing, so that one cannot hide all the others.
Listing? tryListingFromFirestore(Map<String, dynamic> data, String id) {
  try {
    return listingFromFirestore(data, id);
  } catch (e) {
    debugPrint('Listing $id could not be read and was skipped: $e');
    return null;
  }
}

class FirestoreListingService implements ListingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ListingPhotoStorage _photos;

  FirestoreListingService({required this._photos});

  /// Listings from older versions of the app hold the seller's number, and
  /// firestore.rules only accepts a change that removes it.
  static final _withoutPhone = {'sellerPhone': FieldValue.delete()};

  CollectionReference<Map<String, dynamic>> get _listings =>
      _firestore.collection('listings');

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in to continue.');
    }

    return user.uid;
  }

  // Convert Firestore document into Listing object.
  Listing _listingFromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw Exception('Listing data could not be found.');
    }

    return listingFromFirestore(data, document.id);
  }

  /// The readable listings of a query; damaged ones are left out.
  List<Listing> _listingsFromQuery(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return [
      for (final document in snapshot.docs)
        ?tryListingFromFirestore(document.data(), document.id),
    ];
  }

  // Apply filters locally.
  List<Listing> _applyFilters(
    List<Listing> listings,
    ListingFilter filter,
  ) {
    var results = listings.where((listing) {
      if (listing.status != ListingStatus.active) {
        return false;
      }

      if (filter.brand != null &&
          listing.brand.toLowerCase() != filter.brand!.toLowerCase()) {
        return false;
      }

      if (filter.minPrice != null &&
          listing.askingPrice < filter.minPrice!) {
        return false;
      }

      if (filter.maxPrice != null &&
          listing.askingPrice > filter.maxPrice!) {
        return false;
      }

      if (filter.city != null &&
          listing.sellerCity.toLowerCase() != filter.city!.toLowerCase()) {
        return false;
      }

      if (filter.storage != null &&
          listing.storage != filter.storage) {
        return false;
      }

      if (filter.ptaStatus != null &&
          listing.ptaStatus != filter.ptaStatus) {
        return false;
      }

      if (filter.condition != null &&
          listing.condition != filter.condition) {
        return false;
      }

      if (filter.ageRange != null &&
          listing.ageRange != filter.ageRange) {
        return false;
      }

      if (filter.hasBoxAndCharger && !listing.hasBoxAndCharger) {
        return false;
      }

      if (filter.query.trim().isNotEmpty) {
        final query = filter.query.trim().toLowerCase();

        final searchableText = [
          listing.brand,
          listing.model,
          listing.storage,
          listing.sellerCity,
          listing.description,
        ].join(' ').toLowerCase();

        if (!searchableText.contains(query)) {
          return false;
        }
      }

      return true;
    }).toList();

    switch (filter.sort) {
      case ListingSort.newest:
        results.sort(
          (a, b) => b.createdAt.compareTo(a.createdAt),
        );
        break;

      case ListingSort.priceLow:
        results.sort(
          (a, b) => a.askingPrice.compareTo(b.askingPrice),
        );
        break;

      case ListingSort.priceHigh:
        results.sort(
          (a, b) => b.askingPrice.compareTo(a.askingPrice),
        );
        break;
    }

    return results;
  }

  @override
  Future<List<Listing>> getListings(ListingFilter filter) async {
    try {
      final snapshot = await _listings.get();

      final listings = _listingsFromQuery(snapshot);

      return _applyFilters(listings, filter);
    } catch (e) {
      throw Exception('Could not load listings: $e');
    }
  }

  @override
  Future<Listing> getListing(String id) async {
    try {
      final document = await _listings.doc(id).get();

      if (!document.exists) {
        throw Exception('This listing no longer exists.');
      }

      return _listingFromDocument(document);
    } catch (e) {
      throw Exception('Could not load product details: $e');
    }
  }

  @override
  Future<List<Listing>> getMyListings() async {
    try {
      final snapshot = await _listings
          .where('sellerId', isEqualTo: _userId)
          .get();

      final listings = _listingsFromQuery(snapshot);

      listings.sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      return listings;
    } catch (e) {
      throw Exception('Could not load your listings: $e');
    }
  }

  @override
  Future<Listing> createListing(
    Listing listing,
    List<File> photos,
  ) async {
    try {
      if (listing.sellerId != _userId) {
        throw Exception(
          'You can only create listings for your own account.',
        );
      }

      // Checked before the upload; firestore.rules enforces it.
      if (!await confirmEmailVerified(_auth.currentUser!)) {
        throw const EmailNotVerifiedException();
      }

      // Photos first, so a listing never appears without them.
      final document = _listings.doc();
      final newUrls = await _photos.upload(
        sellerId: _userId,
        listingId: document.id,
        photos: photos,
      );

      final data = listing.toMap();
      data['photoUrls'] = [...listing.photoUrls, ...newUrls];

      try {
        await document.set({
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        await _photos.delete(newUrls);
        rethrow;
      }

      return Listing.fromMap(data, document.id);
    } on PhotoUploadException {
      rethrow;
    } on EmailNotVerifiedException {
      rethrow;
    } catch (e) {
      throw Exception('Could not create listing: $e');
    }
  }

  @override
  Future<Listing> updateListing(
    Listing listing,
    List<File> newPhotos,
  ) async {
    try {
      final document = _listings.doc(listing.id);
      final existingDocument = await document.get();

      if (!existingDocument.exists) {
        throw Exception('Listing not found.');
      }

      final existingData = existingDocument.data()!;

      if (existingData['sellerId'] != _userId) {
        throw Exception('You are not allowed to edit this listing.');
      }

      final newUrls = await _photos.upload(
        sellerId: _userId,
        listingId: listing.id,
        photos: newPhotos,
      );

      final data = listing.toMap();
      data['photoUrls'] = [...listing.photoUrls, ...newUrls];

      try {
        // The date never changes, and sending it back could lose precision.
        await document.update({...data, ..._withoutPhone}..remove('createdAt'));
      } catch (_) {
        await _photos.delete(newUrls);
        rethrow;
      }

      // Only now is it safe to delete the photos the seller removed.
      final oldUrls = List<String>.from(existingData['photoUrls'] ?? const []);
      await _photos.delete(oldUrls.where((url) => !listing.photoUrls.contains(url)));

      return Listing.fromMap(data, listing.id);
    } on PhotoUploadException {
      rethrow;
    } catch (e) {
      throw Exception('Could not update listing: $e');
    }
  }

  @override
  Future<void> markAsSold(String listingId) async {
    try {
      final document = _listings.doc(listingId);
      final snapshot = await document.get();

      if (!snapshot.exists) {
        throw Exception('Listing not found.');
      }

      if (snapshot.data()?['sellerId'] != _userId) {
        throw Exception('You cannot update this listing.');
      }

      await document.update({
        'status': ListingStatus.sold.name,
        ..._withoutPhone,
      });
    } catch (e) {
      throw Exception('Could not mark listing as sold: $e');
    }
  }

  @override
  Future<void> deleteListing(String listingId) async {
    try {
      final document = _listings.doc(listingId);
      final snapshot = await document.get();

      if (!snapshot.exists) {
        throw Exception('Listing not found.');
      }

      final data = snapshot.data()!;

      if (data['sellerId'] != _userId) {
        throw Exception('You cannot delete this listing.');
      }

      await document.delete();
      await _photos.delete(List<String>.from(data['photoUrls'] ?? const []));
    } catch (e) {
      throw Exception('Could not delete listing: $e');
    }
  }

  @override
  Future<List<Listing>> getSavedListings() async {
    try {
      final savedSnapshot = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('savedListings')
          .get();

      final listings = <Listing>[];

      for (final savedDocument in savedSnapshot.docs) {
        final listingDocument = await _listings
            .doc(savedDocument.id)
            .get();

        final data = listingDocument.data();
        if (data == null) continue;

        final listing = tryListingFromFirestore(data, listingDocument.id);

        if (listing != null && listing.status == ListingStatus.active) {
          listings.add(listing);
        }
      }

      return listings;
    } catch (e) {
      throw Exception('Could not load saved listings: $e');
    }
  }

  @override
  Future<void> setSaved(
    String listingId,
    bool saved,
  ) async {
    try {
      final userId = _userId;

      final savedReference = _firestore
          .collection('users')
          .doc(userId)
          .collection('savedListings')
          .doc(listingId);

      if (saved) {
        final listingDocument = await _listings.doc(listingId).get();

        if (!listingDocument.exists) {
          throw Exception('This listing no longer exists.');
        }

        await savedReference.set({
          'savedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await savedReference.delete();
      }
    } catch (e) {
      throw Exception('Could not update saved listing: $e');
    }
  }
}
