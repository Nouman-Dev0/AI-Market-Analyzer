
import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/constants.dart';
import '../models/listing.dart';
import '../models/price_estimate.dart';

/// Contract for price estimation.
abstract class PriceService {
  Future<PriceEstimate> estimate(Listing listing);
}

/// One price record from the local dataset.
class PriceRecord {
  final String brand;
  final String model;
  final String storage;
  final String ptaStatus;
  final String condition;
  final int price;
  final DateTime date;
  final String source;

  const PriceRecord({
    required this.brand,
    required this.model,
    required this.storage,
    required this.ptaStatus,
    required this.condition,
    required this.price,
    required this.date,
    required this.source,
  });

  factory PriceRecord.fromMap(Map<String, dynamic> m) {
    return PriceRecord(
      brand: m['brand'] as String,
      model: m['model'] as String,
      storage: m['storage'] as String,
      ptaStatus: m['ptaStatus'] as String,
      condition: m['condition'] as String,
      price: (m['price'] as num).toInt(),
      date: DateTime.parse(m['date'] as String),
      source: m['source'] as String,
    );
  }
}

/// Loads price records from the bundled JSON asset.
class AssetPriceService implements PriceService {
  @override
  Future<PriceEstimate> estimate(Listing listing) async {
    try {
      final raw = await rootBundle.loadString(
        'assets/price_data.json',
      );

      final data = jsonDecode(raw) as Map<String, dynamic>;
      final records = data['records'] as List;

      return estimatePrice(
        listing,
        [
          for (final item in records)
            PriceRecord.fromMap(
              Map<String, dynamic>.from(item as Map),
            ),
        ],
        isSample: data['sample'] == true,
      );
    } catch (_) {
      return PriceEstimate.insufficientData(
        message: 'The price data could not be read.',
      );
    }
  }
}

/// Minimum number of comparable records.
const int kMinComparables = 3;

/// Ignore prices older than 180 days.
const Duration kMaxPriceAge = Duration(days: 180);

const String kSamplePriceNotice =
    'Sample prices for testing only. These are not real market prices.';

/// Estimates a fair price range using comparable phone records.
PriceEstimate estimatePrice(
  Listing listing,
  List<PriceRecord> records, {
  bool isSample = false,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();

  final key = phoneKey(listing.brand, listing.model);

  final samePhone = records.where((record) {
    final age = today.difference(record.date);

    return phoneKey(record.brand, record.model) == key &&
        _normalize(record.storage) ==
            _normalize(listing.storage) &&
        _normalize(record.ptaStatus) ==
            _normalize(listing.ptaStatus) &&
        !age.isNegative &&
        age <= kMaxPriceAge;
  }).toList();

  final step = kConditions.indexOf(listing.condition);

  List<PriceRecord> within(int steps) {
    return _withoutOutliers([
      for (final record in samePhone)
        if (step >= 0 &&
            (kConditions.indexOf(record.condition) - step).abs() <=
                steps)
          record,
    ]);
  }

  var used = within(0);

  final widened = used.length < kMinComparables;

  if (widened) {
    used = within(1);
  }

  if (used.length < kMinComparables) {
    return PriceEstimate.insufficientData(
      message: [
        'There are not enough comparable prices for this phone to estimate a fair range.',
        if (isSample) kSamplePriceNotice,
      ].join(' '),
    );
  }

  final prices = used.map((record) => record.price).toList()
    ..sort();

  final notes = [
    if (widened)
      'Includes phones in slightly better or worse condition.',
    if (isSample) kSamplePriceNotice,
  ];

  return PriceEstimate(
    minPrice: prices.first,
    maxPrice: prices.last,
    comparableCount: used.length,
    dataFreshness: _freshness(used),
    hasEnoughData: true,
    message: notes.isEmpty ? null : notes.join(' '),
  );
}

/// Removes prices that are unusually far from the median.
List<PriceRecord> _withoutOutliers(
  List<PriceRecord> records,
) {
  if (records.length < kMinComparables) {
    return records;
  }

  final sorted = records.map((record) => record.price).toList()
    ..sort();

  final middle = sorted.length ~/ 2;

  final median = sorted.length.isOdd
      ? sorted[middle].toDouble()
      : (sorted[middle - 1] + sorted[middle]) / 2;

  return records.where((record) {
    return record.price >= median * 0.6 &&
        record.price <= median * 1.4;
  }).toList();
}

/// Creates a readable date range for the selected prices.
String _freshness(List<PriceRecord> records) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  final dates = records.map((record) => record.date).toList()
    ..sort();

  String label(DateTime date) =>
      '${months[date.month - 1]} ${date.year}';

  final from = label(dates.first);
  final to = label(dates.last);

  return from == to
      ? 'Prices from $from'
      : 'Prices from $from to $to';
}

/// Normalizes text for consistent comparisons.
String _normalize(String value) {
  return value.trim().toLowerCase().replaceAll(
        RegExp(r'\s+'),
        ' ',
      );
}

/// Makes equivalent phone names match consistently.
///
/// Examples:
/// Samsung + Galaxy A52 = Samsung + A52
/// Redmi + 12 = Xiaomi + Redmi 12
/// Apple + iPhone 11 = iPhone + 11
String phoneKey(String brand, String model) {
  final maker = _normalize(brand);

  var group = maker;

  if (maker == 'redmi' || maker == 'xiaomi') {
    group = 'xiaomi';
  } else if (maker == 'apple' || maker == 'iphone') {
    group = 'apple';
  } else if (maker == 'samsung' || maker == 'galaxy') {
    group = 'samsung';
  }

  var name = model.toLowerCase().replaceAll('+', ' plus ');

  // Remove common manufacturer and model-family prefixes.
  name = name.replaceAll(
    RegExp(
      r'\b(?:apple|iphone|samsung|galaxy|xiaomi|redmi)\b',
      caseSensitive: false,
    ),
    ' ',
  );

  // Remove the maker name for other brands too.
  if (![
    'redmi',
    'xiaomi',
    'apple',
    'iphone',
    'samsung',
    'galaxy',
  ].contains(maker)) {
    name = name.replaceAll(
      RegExp(
        '\\b${RegExp.escape(maker)}\\b',
        caseSensitive: false,
      ),
      ' ',
    );
  }

  final normalizedName = name.replaceAll(
    RegExp(r'[^a-z0-9]'),
    '',
  );

  return '$group|$normalizedName';
}
