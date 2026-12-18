
import 'dart:io'; // Imports files and network errors

import 'package:cloud_firestore/cloud_firestore.dart'; // Imports the Firestore database
import 'package:firebase_auth/firebase_auth.dart'; // Imports Firebase login
import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint

import '../models/listing.dart'; // Imports the listing data model
import 'listing_photo_storage.dart'; // Imports the listing photo storage
import 'listing_service.dart'; // Imports the listing service
import 'verified_user.dart'; // Imports the verified user

/// A listing as stored in Firestore. createdAt is a server timestamp, or
/// milliseconds in listings posted by older versions of the app.
Listing listingFromFirestore(Map<String, dynamic> data, String id) { // Builds a listing from a database document
  final createdAt = data['createdAt']; // Reads the date

  return Listing.fromMap({ // Returns the listing
    ...data, // Takes all stored fields
    if (createdAt is Timestamp) 'createdAt': createdAt.millisecondsSinceEpoch, // Turns the database date into a number
  }, id); // Adds the document id
}

/// Null for a damaged listing, so that one cannot hide all the others.
Listing? tryListingFromFirestore(Map<String, dynamic> data, String id) { // The same, but skips broken documents
  try { // Try this; errors are handled below
    return listingFromFirestore(data, id); // Tries to read it
  } catch (e) { // If anything goes wrong
    debugPrint('Listing $id could not be read and was skipped: $e'); // Writes the broken document to the log
    return null; // Returns nothing
  }
}

class FirestoreListingService implements ListingService { // One version of the listing service
  final FirebaseFirestore _firestore = FirebaseFirestore.instance; // The Firestore database
  final FirebaseAuth _auth = FirebaseAuth.instance; // The Firebase login tool
  final ListingPhotoStorage _photos; // Holds the photos

  FirestoreListingService({required this._photos}); // Needs a place to store photos

  /// Listings from older versions of the app hold the seller's number, and
  /// firestore.rules only accepts a change that removes it.
  static final _withoutPhone = {'sellerPhone': FieldValue.delete()}; // Removes the phone number from old listings

  CollectionReference<Map<String, dynamic>> get _listings => // The collection with all listings
      _firestore.collection('listings'); // Its name in the database

  String get _userId { // The id of the signed-in user
    final user = _auth.currentUser; // The current Firebase login

    if (user == null) { // When the signed-in user is missing
      throw Exception('Please log in to continue.'); // Stops with this error
    }

    return user.uid; // Returns the id
  }

  // Convert Firestore document into Listing object.
  Listing _listingFromDocument( // Reads one listing
    DocumentSnapshot<Map<String, dynamic>> document, // Takes the document
  ) { // Starts the function body
    final data = document.data(); // The stored fields

    if (data == null) { // When the data is missing
      throw Exception('Listing data could not be found.'); // Stops with this error
    }

    return listingFromFirestore(data, document.id); // Turns them into a listing
  }

  /// The readable listings of a query; damaged ones are left out.
  List<Listing> _listingsFromQuery( // Reads many listings
    QuerySnapshot<Map<String, dynamic>> snapshot, // Takes the snapshot
  ) { // Starts the function body
    return [ // Returns this list
      for (final document in snapshot.docs) // Goes through the documents
        ?tryListingFromFirestore(document.data(), document.id), // Adds it when it can be read
    ];
  }

  // Apply filters locally.
  List<Listing> _applyFilters( // Keeps the listings that match the filter
    List<Listing> listings, // Takes the listings
    ListingFilter filter, // Takes the search filter
  ) { // Starts the function body
    var results = listings.where((listing) { // Checks each listing
      if (listing.status != ListingStatus.active) { // Leaves out sold phones
        return false; // Returns no
      }

      if (filter.brand != null && // When this filter is set: brand, and
          listing.brand.toLowerCase() != filter.brand!.toLowerCase()) { // The phone does not match it: brand
        return false; // Returns no
      }

      if (filter.minPrice != null && // When this filter is set: min price, and
          listing.askingPrice < filter.minPrice!) { // The phone does not match it: asking price
        return false; // Returns no
      }

      if (filter.maxPrice != null && // When this filter is set: max price, and
          listing.askingPrice > filter.maxPrice!) { // The phone does not match it: asking price
        return false; // Returns no
      }

      if (filter.city != null && // When this filter is set: city, and
          listing.sellerCity.toLowerCase() != filter.city!.toLowerCase()) { // The phone does not match it: seller city
        return false; // Returns no
      }

      if (filter.storage != null && // When this filter is set: storage, and
          listing.storage != filter.storage) { // The phone does not match it: storage
        return false; // Returns no
      }

      if (filter.ptaStatus != null && // When this filter is set: PTA status, and
          listing.ptaStatus != filter.ptaStatus) { // The phone does not match it: PTA status
        return false; // Returns no
      }

      if (filter.condition != null && // When this filter is set: condition, and
          listing.condition != filter.condition) { // The phone does not match it: condition
        return false; // Returns no
      }

      if (filter.ageRange != null && // When this filter is set: age range, and
          listing.ageRange != filter.ageRange) { // The phone does not match it: age range
        return false; // Returns no
      }

      if (filter.hasBoxAndCharger && !listing.hasBoxAndCharger) { // Box and charger wanted, but not included
        return false; // Returns no
      }

      if (filter.query.trim().isNotEmpty) { // When there is a search text
        final query = filter.query.trim().toLowerCase(); // The search text in small letters

        final searchableText = [ // The text to search in
          listing.brand, // Uses the brand of the phone
          listing.model, // Uses the model of the phone
          listing.storage, // Uses the storage of the phone
          listing.sellerCity, // Uses the seller city of the phone
          listing.description, // Uses the description of the phone
        ].join(' ').toLowerCase(); // Joins it all in small letters

        if (!searchableText.contains(query)) { // Leaves it out when the text is not found
          return false; // Returns no
        }
      }

      return true; // Returns yes
    }).toList(); // Turns the result into a list

    switch (filter.sort) { // Checks the sort order
      case ListingSort.newest: // When it is "newest"
        results.sort( // Sorts the results
          (a, b) => b.createdAt.compareTo(a.createdAt), // Newest first
        );
        break; // Leaves the switch or loop

      case ListingSort.priceLow: // When it is "price low"
        results.sort( // Sorts the results
          (a, b) => a.askingPrice.compareTo(b.askingPrice), // Cheapest first
        );
        break; // Leaves the switch or loop

      case ListingSort.priceHigh: // When it is "price high"
        results.sort( // Sorts the results
          (a, b) => b.askingPrice.compareTo(a.askingPrice), // Most expensive first
        );
        break; // Leaves the switch or loop
    }

    return results; // Returns the matching phones
  }

  @override // Replaces the version from the parent class
  Future<List<Listing>> getListings(ListingFilter filter) async { // Gets the phones for the home screen
    try { // Try this; errors are handled below
      final snapshot = await _listings.get(); // Loads all listings

      final listings = _listingsFromQuery(snapshot); // Turns them into listing objects

      return _applyFilters(listings, filter); // Keeps only the matching ones
    } catch (e) { // If anything goes wrong
      throw Exception('Could not load listings: $e'); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<Listing> getListing(String id) async { // Gets one listing
    try { // Try this; errors are handled below
      final document = await _listings.doc(id).get(); // Loads its document

      if (!document.exists) { // When it does not exist
        throw Exception('This listing no longer exists.'); // Stops with this error
      }

      return _listingFromDocument(document); // Returns the listing
    } catch (e) { // If anything goes wrong
      throw Exception('Could not load product details: $e'); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<List<Listing>> getMyListings() async { // Gets the user's own listings
    try { // Try this; errors are handled below
      final snapshot = await _listings // Asks the database
          .where('sellerId', isEqualTo: _userId) // for listings of this seller
          .get(); // Runs the request

      final listings = _listingsFromQuery(snapshot); // Turns them into listing objects

      listings.sort( // Sorts the listings
        (a, b) => b.createdAt.compareTo(a.createdAt), // Newest first
      );

      return listings; // Returns the listings
    } catch (e) { // If anything goes wrong
      throw Exception('Could not load your listings: $e'); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<Listing> createListing( // Posts a new listing
    Listing listing, // Takes the listing
    List<File> photos, // Takes the photos
  ) async { // Starts the function body
    try { // Try this; errors are handled below
      if (listing.sellerId != _userId) { // The seller must be the signed-in user
        throw Exception( // Stops with the error below
          'You can only create listings for your own account.', // Tells the user why not
        );
      }

      // Checked before the upload; firestore.rules enforces it.
      if (!await confirmEmailVerified(_auth.currentUser!)) { // The email must be verified
        throw const EmailNotVerifiedException(); // Stops with this error
      }

      // Photos first, so a listing never appears without them.
      final document = _listings.doc(); // Creates a document with a new id
      final newUrls = await _photos.upload( // Uploads the photos first
        sellerId: _userId, // Sets the seller's user id
        listingId: document.id, // Sets the listing's id
        photos: photos, // Passes on the photos
      );

      final data = listing.toMap(); // The fields to store
      data['photoUrls'] = [...listing.photoUrls, ...newUrls]; // Old and new photo links together

      try { // Try this; errors are handled below
        await document.set({ // Saves the listing
          ...data, // Takes all stored fields
          'createdAt': FieldValue.serverTimestamp(), // Sets when it was created
        });
      } catch (_) { // If anything goes wrong
        await _photos.delete(newUrls); // Removes the photos when saving failed
        rethrow; // Passes the same error on to the caller
      }

      return Listing.fromMap(data, document.id); // Returns the saved listing
    } on PhotoUploadException { // If this error happens: photo upload exception
      rethrow; // Passes the same error on to the caller
    } on EmailNotVerifiedException { // If this error happens: email not verified exception
      rethrow; // Passes the same error on to the caller
    } catch (e) { // If anything goes wrong
      throw Exception('Could not create listing: $e'); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<Listing> updateListing( // Saves changes to a listing
    Listing listing, // Takes the listing
    List<File> newPhotos, // Takes the new photos
  ) async { // Starts the function body
    try { // Try this; errors are handled below
      final document = _listings.doc(listing.id); // The document of this listing
      final existingDocument = await document.get(); // Loads the stored version

      if (!existingDocument.exists) { // When it was deleted meanwhile
        throw Exception('Listing not found.'); // Stops with this error
      }

      final existingData = existingDocument.data()!; // The stored fields

      if (existingData['sellerId'] != _userId) { // Only the seller can change it
        throw Exception('You are not allowed to edit this listing.'); // Stops with this error
      }

      final newUrls = await _photos.upload( // Uploads the photos first
        sellerId: _userId, // Sets the seller's user id
        listingId: listing.id, // Sets the listing's id
        photos: newPhotos, // Sets the photos
      );

      final data = listing.toMap(); // The fields to store
      data['photoUrls'] = [...listing.photoUrls, ...newUrls]; // Old and new photo links together

      try { // Try this; errors are handled below
        // The date never changes, and sending it back could lose precision.
        await document.update({...data, ..._withoutPhone}..remove('createdAt')); // Saves the changes; the date stays the same
      } catch (_) { // If anything goes wrong
        await _photos.delete(newUrls); // Removes the photos when saving failed
        rethrow; // Passes the same error on to the caller
      }

      // Only now is it safe to delete the photos the seller removed.
      final oldUrls = List<String>.from(existingData['photoUrls'] ?? const []); // The photos from before
      await _photos.delete(oldUrls.where((url) => !listing.photoUrls.contains(url))); // Deletes photos that are no longer used

      return Listing.fromMap(data, listing.id); // Returns the changed listing
    } on PhotoUploadException { // If this error happens: photo upload exception
      rethrow; // Passes the same error on to the caller
    } catch (e) { // If anything goes wrong
      throw Exception('Could not update listing: $e'); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<void> markAsSold(String listingId) async { // Marks a phone as sold
    try { // Try this; errors are handled below
      final document = _listings.doc(listingId); // The document of this listing
      final snapshot = await document.get(); // Loads the stored version

      if (!snapshot.exists) { // When it does not exist
        throw Exception('Listing not found.'); // Stops with this error
      }

      if (snapshot.data()?['sellerId'] != _userId) { // Only the seller can do this
        throw Exception('You cannot update this listing.'); // Stops with this error
      }

      await document.update({ // Saves the change
        'status': ListingStatus.sold.name, // Sets the current status
        ..._withoutPhone, // Also removes an old phone number
      });
    } catch (e) { // If anything goes wrong
      throw Exception('Could not mark listing as sold: $e'); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<void> deleteListing(String listingId) async { // Deletes a listing
    try { // Try this; errors are handled below
      final document = _listings.doc(listingId); // The document of this listing
      final snapshot = await document.get(); // Loads the stored version

      if (!snapshot.exists) { // When it does not exist
        throw Exception('Listing not found.'); // Stops with this error
      }

      final data = snapshot.data()!; // The stored fields

      if (data['sellerId'] != _userId) { // Only the seller can delete it
        throw Exception('You cannot delete this listing.'); // Stops with this error
      }

      await document.delete(); // Deletes the document
      await _photos.delete(List<String>.from(data['photoUrls'] ?? const [])); // Deletes its photos
    } catch (e) { // If anything goes wrong
      throw Exception('Could not delete listing: $e'); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<List<Listing>> getSavedListings() async { // Gets the saved phones
    try { // Try this; errors are handled below
      final savedSnapshot = await _firestore // Asks the database
          .collection('users') // Inside "users"
          .doc(_userId) // The profile of this user
          .collection('savedListings') // Inside "savedListings"
          .get(); // Runs the request

      final listings = <Listing>[]; // The phones found; starts empty

      for (final savedDocument in savedSnapshot.docs) { // Goes through the saved ids
        final listingDocument = await _listings // Loads the listing
            .doc(savedDocument.id) // with this id
            .get(); // Runs the request

        final data = listingDocument.data(); // The stored fields
        if (data == null) continue; // Skips it when it was deleted

        final listing = tryListingFromFirestore(data, listingDocument.id); // Reads the listing

        if (listing != null && listing.status == ListingStatus.active) { // Only phones that are still for sale
          listings.add(listing); // Adds it to the list
        }
      }

      return listings; // Returns the listings
    } catch (e) { // If anything goes wrong
      throw Exception('Could not load saved listings: $e'); // Stops with this error
    }
  }

  @override // Replaces the version from the parent class
  Future<void> setSaved( // Saves a phone or removes it
    String listingId, // Takes the listing's id
    bool saved, // Takes the saved
  ) async { // Starts the function body
    try { // Try this; errors are handled below
      final userId = _userId; // The id of the user

      final savedReference = _firestore // The place in the database
          .collection('users') // Inside "users"
          .doc(userId) // The profile of this user
          .collection('savedListings') // Inside "savedListings"
          .doc(listingId); // The entry for this phone

      if (saved) { // When it should be saved
        final listingDocument = await _listings.doc(listingId).get(); // Loads the listing first

        if (!listingDocument.exists) { // When it does not exist
          throw Exception('This listing no longer exists.'); // Stops with this error
        }

        await savedReference.set({ // Saves the entry
          'savedAt': FieldValue.serverTimestamp(), // The server sets the date
        });
      } else { // Otherwise
        await savedReference.delete(); // Removes the entry
      }
    } catch (e) { // If anything goes wrong
      throw Exception('Could not update saved listing: $e'); // Stops with this error
    }
  }
}
