
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/listing.dart';
import '../services/listing_service.dart';
import '../services/service_registry.dart';

/// Home feed, My Listings and Saved.
/// Screens read the public fields and call the methods;
/// only this class talks to the ListingService.
class ListingProvider extends ChangeNotifier {
  ListingService get _svc => ServiceRegistry.listings;

  String? _userId;

  // Home feed
  List<Listing> feed = [];
  bool feedLoading = false;
  String? feedError;
  ListingFilter filter = ListingFilter();

  // My Listings
  List<Listing> myListings = [];
  bool myLoading = false;
  String? myError;

  // Saved
  List<Listing> saved = [];
  Set<String> savedIds = {};
  bool savedLoading = false;
  String? savedError;

  // Actions
  bool busy = false;
  String? actionError;

  bool isSaved(String id) => savedIds.contains(id);

  /// Called when a different person signs in or out.
  void onUserChanged(String? id) {
    if (id == _userId) return;

    _userId = id;

    feed = [];
    myListings = [];
    saved = [];
    savedIds = {};

    feedError = null;
    myError = null;
    savedError = null;
    actionError = null;

    filter = ListingFilter();

    notifyListeners();
  }

  Future<void> loadFeed({ListingFilter? newFilter}) async {
    if (newFilter != null) {
      filter = newFilter;
    }

    feedLoading = true;
    feedError = null;
    notifyListeners();

    try {
      feed = await _svc.getListings(filter);
    } catch (e) {
      feedError = errorMessage(e);
    } finally {
      feedLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMyListings() async {
    myLoading = true;
    myError = null;
    notifyListeners();

    try {
      myListings = await _svc.getMyListings();
    } catch (e) {
      myError = errorMessage(e);
    } finally {
      myLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSaved() async {
    savedLoading = true;
    savedError = null;
    notifyListeners();

    try {
      saved = await _svc.getSavedListings();
      savedIds = saved.map((listing) => listing.id).toSet();
    } catch (e) {
      savedError = errorMessage(e);
    } finally {
      savedLoading = false;
      notifyListeners();
    }
  }

  /// Heart button. Updates the UI immediately and rolls back if backend fails.
  Future<bool> toggleSaved(String id) async {
    final wasSaved = savedIds.contains(id);

    if (wasSaved) {
      savedIds.remove(id);
    } else {
      savedIds.add(id);
    }

    notifyListeners();

    try {
      await _svc.setSaved(id, !wasSaved);

      if (wasSaved) {
        saved.removeWhere((listing) => listing.id == id);
      }

      return true;
    } catch (e) {
      if (wasSaved) {
        savedIds.add(id);
      } else {
        savedIds.remove(id);
      }

      actionError = errorMessage(e);
      notifyListeners();

      return false;
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    busy = true;
    actionError = null;
    notifyListeners();

    try {
      await action();
      return true;
    } catch (e) {
      actionError = errorMessage(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Convert picked XFiles into dart:io Files before sending them
  /// to the listing service.
  List<File> _convertPhotos(List<dynamic> photos) {
    return photos.map((photo) {
      return File(photo.path as String);
    }).toList();
  }

  Future<bool> createListing(ListingDraft draft, AppUser seller) {
    return _run(() async {
      final photos = _convertPhotos(draft.newPhotos);

      // First, so that a phone is never for sale without a way to ask about it.
      await ServiceRegistry.contacts.saveMine(seller.phone);

      final created = await _svc.createListing(
        draft.toListing(seller),
        photos,
      );

      myListings = [created, ...myListings];
    });
  }

  Future<bool> updateListing(
    Listing existing,
    ListingDraft draft,
    AppUser seller,
  ) {
    return _run(() async {
      final photos = _convertPhotos(draft.newPhotos);

      await ServiceRegistry.contacts.saveMine(seller.phone);

      final updated = await _svc.updateListing(
        draft.toListing(
          seller,
          id: existing.id,
          createdAt: existing.createdAt,
          status: existing.status,
        ),
        photos,
      );

      myListings = myListings
          .map((listing) => listing.id == updated.id ? updated : listing)
          .toList();
    });
  }

  Future<bool> markAsSold(String id) {
    return _run(() async {
      await _svc.markAsSold(id);
      myListings = await _svc.getMyListings();
    });
  }

  Future<bool> deleteListing(String id) {
    return _run(() async {
      await _svc.deleteListing(id);
      myListings =
          myListings.where((listing) => listing.id != id).toList();
    });
  }
}
