
import 'dart:io'; // Imports files and network errors

import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint

import '../models/app_user.dart'; // Imports the app user data model
import '../models/listing.dart'; // Imports the listing data model
import '../services/listing_service.dart'; // Imports the listing service
import '../services/service_registry.dart'; // Imports the service registry

/// Home feed, My Listings and Saved.
/// Screens read the public fields and call the methods;
/// only this class talks to the ListingService.
class ListingProvider extends ChangeNotifier { // Shares the listing state with the screens
  ListingService get _svc => ServiceRegistry.listings; // Shortcut to the listing service

  String? _userId; // Holds the user id (text, may be empty)

  // Home feed
  List<Listing> feed = []; // The phones on the home screen
  bool feedLoading = false; // Remembers "feed loading"; starts as no
  String? feedError; // Holds the feed error (text, may be empty)
  ListingFilter filter = ListingFilter(); // The filter in use

  // My Listings
  List<Listing> myListings = []; // The phones this user sells
  bool myLoading = false; // Remembers "my loading"; starts as no
  String? myError; // Holds my error (text, may be empty)

  // Saved
  List<Listing> saved = []; // The phones this user saved
  Set<String> savedIds = {}; // Ids of the saved phones, for a fast check
  bool savedLoading = false; // Remembers "saved loading"; starts as no
  String? savedError; // Holds the saved error (text, may be empty)

  // Actions
  bool busy = false; // Remembers "busy"; starts as no
  String? actionError; // Holds the action error (text, may be empty)

  bool isSaved(String id) => savedIds.contains(id); // Whether a phone is saved

  /// Called when a different person signs in or out.
  void onUserChanged(String? id) { // Runs when someone logs in or out
    if (id == _userId) return; // Nothing to do for the same user

    _userId = id; // Remembers the new user

    feed = []; // Empties the feed
    myListings = []; // Empties my listings
    saved = []; // Empties the saved
    savedIds = {}; // Empties the saved ids

    feedError = null; // Clears the feed error
    myError = null; // Clears my error
    savedError = null; // Clears the saved error
    actionError = null; // Clears the action error

    filter = ListingFilter(); // Goes back to no filter

    notifyListeners(); // Tells the screens to redraw
  }

  Future<void> loadFeed({ListingFilter? newFilter}) async { // Loads the phones for the home screen
    if (newFilter != null) { // When a new filter was chosen
      filter = newFilter; // Uses the new filter
    }

    feedLoading = true; // Switches on: feed loading
    feedError = null; // Clears the feed error
    notifyListeners(); // Tells the screens to redraw

    try { // Try this; errors are handled below
      feed = await _svc.getListings(filter); // Gets the phones that match
    } catch (e) { // If anything goes wrong
      feedError = errorMessage(e); // Keeps a readable error to show
    } finally { // Always runs, after success or failure
      feedLoading = false; // Switches off: feed loading
      notifyListeners(); // Tells the screens to redraw
    }
  }

  Future<void> loadMyListings() async { // Loads the phones this user sells
    myLoading = true; // Switches on: my loading
    myError = null; // Clears my error
    notifyListeners(); // Tells the screens to redraw

    try { // Try this; errors are handled below
      myListings = await _svc.getMyListings(); // Gets them from the service
    } catch (e) { // If anything goes wrong
      myError = errorMessage(e); // Keeps a readable error to show
    } finally { // Always runs, after success or failure
      myLoading = false; // Switches off: my loading
      notifyListeners(); // Tells the screens to redraw
    }
  }

  Future<void> loadSaved() async { // Loads the saved phones
    savedLoading = true; // Switches on: saved loading
    savedError = null; // Clears the saved error
    notifyListeners(); // Tells the screens to redraw

    try { // Try this; errors are handled below
      saved = await _svc.getSavedListings(); // Gets them from the service
      savedIds = saved.map((listing) => listing.id).toSet(); // Collects their ids
    } catch (e) { // If anything goes wrong
      savedError = errorMessage(e); // Keeps a readable error to show
    } finally { // Always runs, after success or failure
      savedLoading = false; // Switches off: saved loading
      notifyListeners(); // Tells the screens to redraw
    }
  }

  /// Heart button. Updates the UI immediately and rolls back if backend fails.
  Future<bool> toggleSaved(String id) async { // Saves a phone, or removes it
    final wasSaved = savedIds.contains(id); // Remembers how it was before

    if (wasSaved) { // When it was saved
      savedIds.remove(id); // Shows it as not saved at once
    } else { // Otherwise
      savedIds.add(id); // Shows it as saved at once
    }

    notifyListeners(); // Tells the screens to redraw

    try { // Try this; errors are handled below
      await _svc.setSaved(id, !wasSaved); // Saves the change in the database

      if (wasSaved) { // When it was saved
        saved.removeWhere((listing) => listing.id == id); // Removes it from the saved list
      }

      return true; // Returns yes
    } catch (e) { // If anything goes wrong
      if (wasSaved) { // When it was saved
        savedIds.add(id); // Shows it as saved at once
      } else { // Otherwise
        savedIds.remove(id); // Shows it as not saved at once
      }

      actionError = errorMessage(e); // Keeps a readable error to show
      notifyListeners(); // Tells the screens to redraw

      return false; // Returns no
    }
  }

  Future<bool> _run(Future<void> Function() action) async { // Runs an action with the busy flag and error handling
    busy = true; // Switches on: busy
    actionError = null; // Clears the action error
    notifyListeners(); // Tells the screens to redraw

    try { // Try this; errors are handled below
      await action(); // Does the actual work
      return true; // Returns yes
    } catch (e) { // If anything goes wrong
      actionError = errorMessage(e); // Keeps a readable error to show
      return false; // Returns no
    } finally { // Always runs, after success or failure
      busy = false; // Switches off: busy
      notifyListeners(); // Tells the screens to redraw
    }
  }

  /// Convert picked XFiles into dart:io Files before sending them
  /// to the listing service.
  List<File> _convertPhotos(List<dynamic> photos) { // Turns picked photos into files
    return photos.map((photo) { // Goes through all photos
      return File(photo.path as String); // Opens the file of this photo
    }).toList(); // Turns the result into a list
  }

  Future<bool> createListing(ListingDraft draft, AppUser seller) { // Posts a new phone
    return _run(() async { // Runs this with the busy flag and error handling
      final photos = _convertPhotos(draft.newPhotos); // Prepares the photos

      // First, so that a phone is never for sale without a way to ask about it.
      await ServiceRegistry.contacts.saveMine(seller.phone); // Saves the seller's private phone number

      final created = await _svc.createListing( // Asks the service to save the listing
        draft.toListing(seller), // Turns the form into a listing
        photos, // Passes on the photos
      );

      myListings = [created, ...myListings]; // Puts the new phone first in the list
    });
  }

  Future<bool> updateListing( // Saves changes to a phone
    Listing existing, // Takes the existing
    ListingDraft draft, // Takes the unsaved form values
    AppUser seller, // Takes the seller
  ) { // Starts the function body
    return _run(() async { // Runs this with the busy flag and error handling
      final photos = _convertPhotos(draft.newPhotos); // Prepares the photos

      await ServiceRegistry.contacts.saveMine(seller.phone); // Saves the seller's private phone number

      final updated = await _svc.updateListing( // Asks the service to save them
        draft.toListing( // Turns the form into a listing
          seller, // The person who sells it
          id: existing.id, // Sets the unique id
          createdAt: existing.createdAt, // Sets when it was created
          status: existing.status, // Sets the current status
        ),
        photos, // Passes on the photos
      );

      myListings = myListings // Updates the list on the screen
          .map((listing) => listing.id == updated.id ? updated : listing) // Replaces only the changed phone
          .toList(); // Turns the result into a list
    });
  }

  Future<bool> markAsSold(String id) { // Marks a phone as sold
    return _run(() async { // Runs this with the busy flag and error handling
      await _svc.markAsSold(id); // Saves that in the database
      myListings = await _svc.getMyListings(); // Gets them from the service
    });
  }

  Future<bool> deleteListing(String id) { // Deletes a phone
    return _run(() async { // Runs this with the busy flag and error handling
      await _svc.deleteListing(id); // Deletes it from the database
      myListings = // Updates the list on the screen
          myListings.where((listing) => listing.id != id).toList(); // Keeps every phone except this one
    });
  }
}
