import 'package:cloud_firestore/cloud_firestore.dart'; // Imports the Firestore database
import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/services/firestore_listing_service.dart'; // Imports the firestore listing service

void main() { // The tests start here
  final posted = DateTime(2026, 12, 17, 10, 30); // The date it was posted
  final good = <String, dynamic>{ // A good listing from the database
    'brand': 'Redmi', // The phone brand: 'Redmi'
    'model': '12', // The phone model: '12'
    'askingPrice': 26500, // The price the seller asks: 26500
    'photoUrls': ['https://example.com/p.jpg'], // Sets the photo links
    'status': 'active', // The current status: 'active'
    'createdAt': Timestamp.fromDate(posted), // Sets when it was created
  };

  test('reads a server date and the older milliseconds', () { // Test: reads a server date and the older milliseconds
    final old = {...good, 'createdAt': posted.millisecondsSinceEpoch}; // An old listing with the date as a number

    expect(listingFromFirestore(good, 'a').createdAt, posted); // Checks that the result is as expected
    expect(listingFromFirestore(old, 'a').createdAt, posted); // Checks that the result is as expected
  });

  test('skips damaged listings instead of failing', () { // Test: skips damaged listings instead of failing
    final damaged = <String, Map<String, dynamic>>{ // Listings that cannot be read
      'a number as a photo': {...good, 'photoUrls': [123]}, // Example to test: a number as a photo
      'an impossible date': {...good, 'createdAt': 9000000000000000}, // Example to test: an impossible date
      'a text price': {...good, 'askingPrice': '26500'}, // Example to test: a text price
      'an unknown status': {...good, 'status': 'hidden'}, // Example to test: an unknown status
    };

    damaged.forEach((what, data) { // Tries each of them
      expect(tryListingFromFirestore(data, 'a'), isNull, reason: what); // Checks that the result is as expected
    });
    expect(tryListingFromFirestore(good, 'a')?.model, '12'); // Checks that the result is as expected
  });
}
