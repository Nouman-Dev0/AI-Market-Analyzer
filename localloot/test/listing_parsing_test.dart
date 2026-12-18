import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/services/firestore_listing_service.dart';

void main() {
  final posted = DateTime(2026, 12, 17, 10, 30);
  final good = <String, dynamic>{
    'brand': 'Redmi',
    'model': '12',
    'askingPrice': 26500,
    'photoUrls': ['https://example.com/p.jpg'],
    'status': 'active',
    'createdAt': Timestamp.fromDate(posted),
  };

  test('reads a server date and the older milliseconds', () {
    final old = {...good, 'createdAt': posted.millisecondsSinceEpoch};

    expect(listingFromFirestore(good, 'a').createdAt, posted);
    expect(listingFromFirestore(old, 'a').createdAt, posted);
  });

  test('skips damaged listings instead of failing', () {
    final damaged = <String, Map<String, dynamic>>{
      'a number as a photo': {...good, 'photoUrls': [123]},
      'an impossible date': {...good, 'createdAt': 9000000000000000},
      'a text price': {...good, 'askingPrice': '26500'},
      'an unknown status': {...good, 'status': 'hidden'},
    };

    damaged.forEach((what, data) {
      expect(tryListingFromFirestore(data, 'a'), isNull, reason: what);
    });
    expect(tryListingFromFirestore(good, 'a')?.model, '12');
  });
}
