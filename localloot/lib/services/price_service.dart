
import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/listing.dart';
import '../models/price_estimate.dart';

/// Calculates used-phone market estimates from the local JSON dataset.
class PriceService {
  static const String _assetPath = 'assets/price_data.json';

  Future<List<Map<String, dynamic>>>? _entriesFuture;

  /// Loads the dataset once and reuses it.
  Future<List<Map<String, dynamic>>> _loadEntries() {
    _entriesFuture ??= _readEntries();
    return _entriesFuture!;
  }

  Future<List<Map<String, dynamic>>> _readEntries() async {
    final jsonString = await rootBundle.loadString(_assetPath);
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;

    final entries = decoded['entries'];

    if (entries is! List) {
      throw const FormatException(
        'Invalid price dataset: entries must be a list.',
      );
    }

    return entries
        .map((entry) => Map<String, dynamic>.from(entry as Map))
        .toList();
  }

  /// Normalizes text for case-insensitive matching.
  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  /// Returns the dataset freshness in a readable format.
  String _formatDate(String? date) {
    if (date == null) return 'Unknown';

    final parsedDate = DateTime.tryParse(date);

    if (parsedDate == null) return date;

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return 'Checked ${parsedDate.day} '
        '${months[parsedDate.month - 1]} ${parsedDate.year}';
  }

  /// Finds the market price estimate for a listing.
  Future<PriceEstimate> estimateForListing(Listing listing) async {
    if (listing.brand.trim().isEmpty ||
        listing.model.trim().isEmpty) {
      return PriceEstimate.insufficientData(
        message: 'Phone brand or model is missing.',
      );
    }

    final entries = await _loadEntries();

    final matchingEntries = entries.where((entry) {
      final brand = entry['brand']?.toString() ?? '';
      final model = entry['model']?.toString() ?? '';

      return _normalize(brand) == _normalize(listing.brand) &&
          _normalize(model) == _normalize(listing.model);
    }).toList();

    if (matchingEntries.isEmpty) {
      return PriceEstimate.insufficientData(
        message: 'No market data found for this phone model.',
      );
    }

    final entry = matchingEntries.first;

    final checkedAt = entry['checkedAt']?.toString();
    final freshness = _formatDate(checkedAt);

    final adCount = (entry['adCount'] as num?)?.toInt() ?? 0;

    final minPrice = (entry['priceMin'] as num?)?.toInt();
    final maxPrice = (entry['priceMax'] as num?)?.toInt();

    final confidence = entry['confidence']?.toString();

    // Do not calculate a market range from weak evidence.
    if (adCount < 5 ||
        confidence == 'low' ||
        confidence == 'insufficient' ||
        minPrice == null ||
        maxPrice == null) {
      return PriceEstimate(
        minPrice: null,
        maxPrice: null,
        comparableCount: adCount,
        dataFreshness: freshness,
        hasEnoughData: false,
        message: 'Not enough reliable advertisements to estimate '
            'this phone model.',
      );
    }

    // The current dataset contains model-level aggregates.
    // Storage, PTA status and condition are not separately verified.
    return PriceEstimate(
      minPrice: minPrice,
      maxPrice: maxPrice,
      comparableCount: adCount,
      dataFreshness: freshness,
      hasEnoughData: true,
      message: 'Model-level asking-price estimate only. '
          'Storage, PTA status and physical condition '
          'are not separately verified.',
    );
  }
}
