
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/listing.dart';
import 'listing_photo_storage.dart';
import 'listing_service.dart';

class FirestoreListingService implements ListingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ListingPhotoStorage _photos = ListingPhotoStorage();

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

    return Listing.fromMap(data, document.id);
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

      final listings = snapshot.docs
          .map(_listingFromDocument)
          .toList();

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

      final listings = snapshot.docs
          .map(_listingFromDocument)
          .toList();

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
        await document.set(data);
      } catch (_) {
        await _photos.delete(newUrls);
        rethrow;
      }

      return Listing.fromMap(data, document.id);
    } on PhotoUploadException {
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
        await document.update(data);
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

        if (listingDocument.exists) {
          final listing = _listingFromDocument(listingDocument);

          if (listing.status == ListingStatus.active) {
            listings.add(listing);
          }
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
