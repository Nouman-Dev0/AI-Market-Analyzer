import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/core/constants.dart';
import 'package:localloot/models/listing.dart';
import 'package:localloot/services/price_service.dart';

final now = DateTime(2026, 12, 15);

Listing phone({
  String brand = 'Samsung',
  String model = 'A52',
  String storage = '128 GB',
  String pta = 'PTA approved',
  String condition = 'Good',
}) =>
    Listing.fromMap({
      'brand': brand,
      'model': model,
      'storage': storage,
      'ptaStatus': pta,
      'condition': condition,
      'askingPrice': 45000,
    }, 'id');

PriceRecord record(
  int price, {
  String model = 'Galaxy A52',
  String storage = '128 GB',
  String pta = 'PTA approved',
  String condition = 'Good',
  DateTime? date,
}) =>
    PriceRecord(
      brand: 'Samsung',
      model: model,
      storage: storage,
      ptaStatus: pta,
      condition: condition,
      price: price,
      date: date ?? DateTime(2026, 12, 1),
      source: 'test',
    );

void main() {
  test('gives the range, count and dates of comparable phones', () {
    final e = estimatePrice(
      phone(),
      [record(46000), record(43000, date: DateTime(2026, 11, 1)), record(45000)],
      now: now,
    );
    expect((e.minPrice, e.maxPrice, e.comparableCount), (43000, 46000, 3));
    expect(e.hasEnoughData, isTrue);
    expect(e.dataFreshness, 'Prices from Nov 2026 to Dec 2026');
    expect(e.message, isNull);
  });

  test('gives no range for fewer than three comparable phones', () {
    final e = estimatePrice(phone(), [record(46000), record(43000)], now: now);
    expect(e.hasEnoughData, isFalse);
    expect(e.isAvailable, isFalse);
    expect(e.message, contains('not enough'));
  });

  test('ignores other phones, and old or future prices', () {
    final good = [record(44000), record(45000)];
    for (final other in [
      record(45000, model: 'A52s'),
      record(45000, storage: '256 GB'),
      record(45000, pta: 'Non-PTA'),
      record(45000, condition: 'Poor'),
      record(45000, date: DateTime(2026, 1, 1)),
      record(45000, date: DateTime(2027, 1, 1)),
    ]) {
      expect(estimatePrice(phone(), [...good, other], now: now).hasEnoughData, isFalse);
    }
  });

  test('widens to the next condition only when needed, and says so', () {
    final widened = estimatePrice(
      phone(),
      [record(44000), record(45000), record(38000, condition: 'Fair')],
      now: now,
    );
    expect((widened.minPrice, widened.comparableCount), (38000, 3));
    expect(widened.message, contains('better or worse condition'));

    final exact = estimatePrice(
      phone(),
      [record(44000), record(45000), record(46000), record(38000, condition: 'Fair')],
      now: now,
    );
    expect((exact.minPrice, exact.comparableCount), (44000, 3));
  });

  test('leaves out a price far from the others', () {
    final e = estimatePrice(
      phone(),
      [record(44000), record(45000), record(46000), record(4500), record(450000)],
      now: now,
    );
    expect((e.minPrice, e.maxPrice, e.comparableCount), (44000, 46000, 3));
  });

  test('matches a phone however it is typed', () {
    expect(phoneKey('Samsung', 'Galaxy A52'), phoneKey('samsung', ' a52 '));
    expect(phoneKey('Apple', 'iPhone 11'), phoneKey('Apple', '11'));
    expect(phoneKey('Redmi', 'Note 12'), phoneKey('Xiaomi', 'Redmi Note 12'));
    expect(phoneKey('Redmi', 'Redmi 12'), phoneKey('Redmi', '12'));
    expect(phoneKey('Infinix', 'Infinix Hot 40'), phoneKey('Infinix', 'hot40'));

    expect(phoneKey('Samsung', 'A52'), isNot(phoneKey('Samsung', 'A52s')));
    expect(phoneKey('Samsung', 'S21'), isNot(phoneKey('Samsung', 'S21+')));
    expect(phoneKey('Redmi', '12'), isNot(phoneKey('Xiaomi', '12')));
  });

  test('sample prices are always labelled', () {
    final enough = [record(44000), record(45000), record(46000)];
    expect(estimatePrice(phone(), enough, now: now, isSample: true).message, kSamplePriceNotice);
    expect(estimatePrice(phone(), [], now: now, isSample: true).message,
        contains(kSamplePriceNotice));
  });

  test('assets/price_data.json is valid', () {
    final data = jsonDecode(File('assets/price_data.json').readAsStringSync()) as Map;
    expect(data['sample'], isA<bool>());
    for (final (i, m) in (data['records'] as List).indexed) {
      final row = 'record ${i + 1}: $m';
      final r = PriceRecord.fromMap(m as Map<String, dynamic>);
      expect(kBrands, contains(r.brand), reason: row);
      expect(r.model.trim(), isNotEmpty, reason: row);
      expect(kStorageOptions, contains(r.storage), reason: row);
      expect(kPtaOptions, contains(r.ptaStatus), reason: row);
      expect(kConditions, contains(r.condition), reason: row);
      expect(r.price, inInclusiveRange(1000, 10000000), reason: row);
      expect(r.source.trim(), isNotEmpty, reason: row);
      if (data['sample'] == false) expect(r.source, isNot('SAMPLE'), reason: row);
    }
  });
}
