import 'dart:io'; // Imports files and network errors

import '../models/listing.dart'; // Imports the listing data model

/// CONTRACT for the storage duo: Firestore for listing data, Firebase Storage
/// for photos. Throw Exception('Plain message') on failure.
abstract class ListingService { // Lists what every listing service must be able to do
  /// Home feed. Active listings only, filtered and sorted as asked.
  /// Text search on `filter.query` can use a keywords field or app-side filtering.
  Future<List<Listing>> getListings(ListingFilter filter); // Gets the phones that match a filter

  Future<Listing> getListing(String id); // Gets one phone

  /// The signed-in user's own listings (active and sold).
  Future<List<Listing>> getMyListings(); // Gets the user's own phones

  /// Uploads [photos] to storage, saves the listing and returns it with its
  /// real id and photo URLs.
  Future<Listing> createListing(Listing listing, List<File> photos); // Posts a phone with photos

  /// listing.photoUrls holds the photos to KEEP. Upload [newPhotos] and
  /// append their URLs. Return the saved listing.
  Future<Listing> updateListing(Listing listing, List<File> newPhotos); // Saves changes to a phone

  Future<void> markAsSold(String listingId); // Marks a phone as sold

  Future<void> deleteListing(String listingId); // Deletes a phone

  /// Saved (favourite) phones of the signed-in user.
  Future<List<Listing>> getSavedListings(); // Gets the saved phones

  Future<void> setSaved(String listingId, bool saved); // Saves a phone or removes it
}
