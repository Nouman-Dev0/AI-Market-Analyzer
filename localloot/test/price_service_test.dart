
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/models/listing.dart';
import 'package:localloot/services/price_service.dart';

void main() {
  late List<PriceRecord> records;

  setUpAll(() {
    final file = File('assets/price_data.json');
    final data = jsonDecode(file.readAsStringSync())
        as Map<String, dynamic>;

    records = [
      for (final item in data['records'] as List)
        PriceRecord.fromMap(
          Map<String, dynamic>.from(item as Map),
        ),
    ];
  });

  Listing createListing({
    required String brand,
    required String model,
  }) {
    return Listing(
      id: 'test-listing',
      sellerId: 'test-seller',
      sellerName: 'Test Seller',
      sellerCity: 'Rawalpindi',
      sellerPhone: '0000000000',
      brand: brand,
      model: model,
      storage: '128 GB',
      ptaStatus: 'PTA approved',
      ageRange: '1-2 years',
      askingPrice: 25000,
      condition: 'Good',
      knownDefects: 'None',
      description: 'Test phone',
      photoUrls: const ['test.jpg'],
      paymentPreferences: const ['Cash on meeting'],
      createdAt: DateTime(2026, 12, 15),
    );
  }

  group('LocalLoot Price Engine Tests', () {
    test('Redmi 12 has sufficient comparable prices', () {
      final result = estimatePrice(
        createListing(brand: 'Redmi', model: '12'),
        records,
        isSample: true,
        now: DateTime(2026, 12, 15),
      );

      expect(result.hasEnoughData, isTrue);
      expect(result.comparableCount, greaterThanOrEqualTo(3));
    expect(result.minPrice!, lessThanOrEqualTo(result.maxPrice!));
      expect(result.message, contains('Sample prices'));
    });

    test('Samsung Galaxy A52 has sufficient comparable prices', () {
      final result = estimatePrice(
        createListing(brand: 'Samsung', model: 'Galaxy A52'),
        records,
        isSample: true,
        now: DateTime(2026, 12, 15),
      );

      expect(result.hasEnoughData, isTrue);
      expect(result.comparableCount, greaterThanOrEqualTo(3));
    });

    test('Apple iPhone 11 has sufficient comparable prices', () {
      final result = estimatePrice(
        createListing(brand: 'Apple', model: 'iPhone 11'),
        records,
        isSample: true,
        now: DateTime(2026, 12, 15),
      );

      expect(result.hasEnoughData, isTrue);
      expect(result.comparableCount, greaterThanOrEqualTo(3));
    });

    test('Infinix Hot 40 returns insufficient data', () {
      final result = estimatePrice(
        createListing(brand: 'Infinix', model: 'Hot 40'),
        records,
        isSample: true,
        now: DateTime(2026, 12, 15),
      );

      expect(result.hasEnoughData, isFalse);
    });
  });
}
