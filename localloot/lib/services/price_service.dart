import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/constants.dart';
import '../models/listing.dart';
import '../models/price_estimate.dart';

/// CONTRACT for the price estimate. Never throws and never guesses: without
/// enough comparable prices it returns [PriceEstimate.insufficientData].
abstract class PriceService {
  Future<PriceEstimate> estimate(Listing listing);
}

/// One reviewed price in assets/price_data.json.
class PriceRecord {
  final String brand;
  final String model;
  final String storage;
  final String ptaStatus;
  final String condition;
  final int price;
  final DateTime date; // when the price was seen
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

  /// Throws when a field is missing or has the wrong type.
  factory PriceRecord.fromMap(Map<String, dynamic> m) => PriceRecord(
        brand: m['brand'] as String,
        model: m['model'] as String,
        storage: m['storage'] as String,
        ptaStatus: m['ptaStatus'] as String,
        condition: m['condition'] as String,
        price: m['price'] as int,
        date: DateTime.parse(m['date'] as String),
        source: m['source'] as String,
      );
}

/// Estimates from the reviewed prices that ship with the app.
class AssetPriceService implements PriceService {
  @override
  Future<PriceEstimate> estimate(Listing listing) async {
    try {
      final data = jsonDecode(await rootBundle.loadString('assets/price_data.json')) as Map;
      return estimatePrice(
        listing,
        [for (final m in data['records'] as List) PriceRecord.fromMap(m as Map<String, dynamic>)],
        isSample: data['sample'] == true,
      );
    } catch (_) {
      return PriceEstimate.insufficientData(message: 'The price data could not be read.');
    }
  }
}

/// Fewer comparable phones than this is too weak for a range.
const int kMinComparables = 3;

/// Older prices no longer say much about today's market.
const Duration kMaxPriceAge = Duration(days: 180);

const String kSamplePriceNotice =
    'Sample prices for testing only. These are not real market prices.';

/// Compares [listing] with recent prices of the same model, storage and PTA
/// status. Uses the same condition when there are enough of those, otherwise
/// also the condition one step better and worse.
PriceEstimate estimatePrice(
  Listing listing,
  List<PriceRecord> records, {
  bool isSample = false,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  final key = phoneKey(listing.brand, listing.model);
  final samePhone = records.where((r) {
    final age = today.difference(r.date);
    return phoneKey(r.brand, r.model) == key &&
        r.storage == listing.storage &&
        r.ptaStatus == listing.ptaStatus &&
        !age.isNegative &&
        age <= kMaxPriceAge;
  });

  final step = kConditions.indexOf(listing.condition);
  List<PriceRecord> within(int steps) => _withoutOutliers([
        for (final r in samePhone)
          if (step >= 0 && (kConditions.indexOf(r.condition) - step).abs() <= steps) r,
      ]);

  var used = within(0);
  final widened = used.length < kMinComparables;
  if (widened) used = within(1);

  if (used.length < kMinComparables) {
    return PriceEstimate.insufficientData(
      message: [
        'There are not enough comparable prices for this phone to estimate a fair range.',
        if (isSample) kSamplePriceNotice,
      ].join(' '),
    );
  }

  final prices = used.map((r) => r.price).toList()..sort();
  final notes = [
    if (widened) 'Includes phones in slightly better or worse condition.',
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

/// Drops prices far from the middle one, such as typing mistakes or scams.
List<PriceRecord> _withoutOutliers(List<PriceRecord> records) {
  if (records.length < kMinComparables) return records;
  final sorted = records.map((r) => r.price).toList()..sort();
  final middle = sorted.length ~/ 2;
  final median = sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
  return records.where((r) => r.price >= median * 0.6 && r.price <= median * 1.4).toList();
}

String _freshness(List<PriceRecord> records) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
  ];
  final dates = records.map((r) => r.date).toList()..sort();
  String label(DateTime d) => '${months[d.month - 1]} ${d.year}';
  final from = label(dates.first);
  final to = label(dates.last);
  return from == to ? 'Prices from $from' : 'Prices from $from to $to';
}

/// The same key however a phone is typed: "Samsung" + "Galaxy A52" and
/// "Samsung" + "a52" match, but "A52" and "A52s" do not.
String phoneKey(String brand, String model) {
  final maker = brand.trim().toLowerCase();
  var name = model.toLowerCase().replaceAll('+', ' plus ');
  // Redmi phones are also sold as "Xiaomi Redmi ...".
  if (maker == 'redmi' && !name.contains('redmi')) name = 'redmi $name';
  name = name.replaceAll(RegExp(r'\b(apple|iphone|samsung|galaxy|xiaomi)\b'), ' ');
  if (maker != 'redmi') name = name.replaceAll(RegExp('\\b${RegExp.escape(maker)}\\b'), ' ');
  final group = maker == 'redmi' ? 'xiaomi' : maker;
  return '$group|${name.replaceAll(RegExp(r'[^a-z0-9]'), '')}';
}
