
import 'dart:convert'; // Imports JSON encoding and decoding
import 'dart:io'; // Imports files and network errors

import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/models/listing.dart'; // Imports the listing data model
import 'package:localloot/services/price_service.dart'; // Imports the price service

void main() { // The tests start here
  late List<PriceRecord> records; // Holds the records

  setUpAll(() { // Runs once, before all tests
    final file = File('assets/price_data.json'); // The real price file of the app
    final data = jsonDecode(file.readAsStringSync()) // Reads the file
        as Map<String, dynamic>; // as a map

    records = [ // Turns it into price records
      for (final item in data['records'] as List) // Goes through the prices
        PriceRecord.fromMap( // Builds one record
          Map<String, dynamic>.from(item as Map), // From this data
        ),
    ];
  });

  Listing createListing({ // Makes a test listing
    required String brand, // Takes the phone brand (required)
    required String model, // Takes the phone model (required)
  }) { // Starts the function body
    return Listing( // Returns the listing object
      id: 'test-listing', // The unique id: 'test-listing'
      sellerId: 'test-seller', // The seller's user id: 'test-seller'
      sellerName: 'Test Seller', // The seller's name: 'Test Seller'
      sellerCity: 'Rawalpindi', // The seller's city: 'Rawalpindi'
      brand: brand, // Passes on the phone brand
      model: model, // Passes on the phone model
      storage: '128 GB', // The storage size: '128 GB'
      ptaStatus: 'PTA approved', // The PTA approval status: 'PTA approved'
      ageRange: '1-2 years', // How old the phone is: '1-2 years'
      askingPrice: 25000, // The price the seller asks: 25000
      condition: 'Good', // The condition of the phone: 'Good'
      knownDefects: 'None', // The defects the seller lists: 'None'
      description: 'Test phone', // The seller's description: 'Test phone'
      photoUrls: const ['test.jpg'], // Sets the photo links
      paymentPreferences: const ['Cash on meeting'], // Sets the accepted payment methods
      createdAt: DateTime(2026, 12, 15), // Sets when it was created
    );
  }

  group('LocalLoot Price Engine Tests', () { // Tests about: LocalLoot Price Engine Tests
    test('Redmi 12 has sufficient comparable prices', () { // Test: Redmi 12 has sufficient comparable prices
      final result = estimatePrice( // Estimates the price
        createListing(brand: 'Redmi', model: '12'), // of a Redmi 12
        records, // with these prices
        isSample: true, // Is sample: yes
        now: DateTime(2026, 12, 15), // on a fixed date
      );

      expect(result.hasEnoughData, isTrue); // Checks that result.hasEnoughData is true
      expect(result.comparableCount, greaterThanOrEqualTo(3)); // Checks that the result is as expected
    expect(result.minPrice!, lessThanOrEqualTo(result.maxPrice!)); // Checks that the result is as expected
      expect(result.message, contains('Sample prices')); // Checks that the result is as expected
    });

    test('Samsung Galaxy A52 has sufficient comparable prices', () { // Test: Samsung Galaxy A52 has sufficient comparable prices
      final result = estimatePrice( // Estimates the price
        createListing(brand: 'Samsung', model: 'Galaxy A52'), // of a Galaxy A52
        records, // with these prices
        isSample: true, // Is sample: yes
        now: DateTime(2026, 12, 15), // on a fixed date
      );

      expect(result.hasEnoughData, isTrue); // Checks that result.hasEnoughData is true
      expect(result.comparableCount, greaterThanOrEqualTo(3)); // Checks that the result is as expected
    });

    test('Apple iPhone 11 has sufficient comparable prices', () { // Test: Apple iPhone 11 has sufficient comparable prices
      final result = estimatePrice( // Estimates the price
        createListing(brand: 'Apple', model: 'iPhone 11'), // of an iPhone 11
        records, // with these prices
        isSample: true, // Is sample: yes
        now: DateTime(2026, 12, 15), // on a fixed date
      );

      expect(result.hasEnoughData, isTrue); // Checks that result.hasEnoughData is true
      expect(result.comparableCount, greaterThanOrEqualTo(3)); // Checks that the result is as expected
    });

    test('Infinix Hot 40 returns insufficient data', () { // Test: Infinix Hot 40 returns insufficient data
      final result = estimatePrice( // Estimates the price
        createListing(brand: 'Infinix', model: 'Hot 40'), // of an Infinix Hot 40
        records, // with these prices
        isSample: true, // Is sample: yes
        now: DateTime(2026, 12, 15), // on a fixed date
      );

      expect(result.hasEnoughData, isFalse); // Checks that result.hasEnoughData is false
    });
  });
}
