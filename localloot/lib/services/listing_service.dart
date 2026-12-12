import 'dart:io';

import '../models/listing.dart';

/// CONTRACT for the storage duo: Firestore for listing data, Firebase Storage
/// for photos. Throw Exception('Plain message') on failure.
abstract class ListingService {
  /// Home feed. Active listings only, filtered and sorted as asked.
  /// Text search on `filter.query` can use a keywords field or app-side filtering.
  Future<List<Listing>> getListings(ListingFilter filter);

  Future<Listing> getListing(String id);

  /// The signed-in user's own listings (active and sold).
  Future<List<Listing>> getMyListings();

  /// Uploads [photos] to storage, saves the listing and returns it with its
  /// real id and photo URLs.
  Future<Listing> createListing(Listing listing, List<File> photos);

  /// listing.photoUrls holds the photos to KEEP. Upload [newPhotos] and
  /// append their URLs. Return the saved listing.
  Future<Listing> updateListing(Listing listing, List<File> newPhotos);

  Future<void> markAsSold(String listingId);

  Future<void> deleteListing(String listingId);

  /// Saved (favourite) phones of the signed-in user.
  Future<List<Listing>> getSavedListings();

  Future<void> setSaved(String listingId, bool saved);
}
