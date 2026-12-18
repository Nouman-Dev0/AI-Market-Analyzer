
import 'dart:convert'; // Imports JSON encoding and decoding

import 'package:flutter/services.dart'; // Imports access to system services such as assets and text input rules

import '../core/constants.dart'; // Imports the constants
import '../models/listing.dart'; // Imports the listing data model
import '../models/price_estimate.dart'; // Imports the price estimate data model

/// Contract for price estimation.
abstract class PriceService { // Lists what every price service must be able to do
  Future<PriceEstimate> estimate(Listing listing); // Estimates a fair price
}

/// One price record from the local dataset.
class PriceRecord { // Defines the type "price record"
  final String brand; // Holds the phone brand (text)
  final String model; // Holds the phone model (text)
  final String storage; // Holds the storage size (text)
  final String ptaStatus; // Holds the PTA approval status (text)
  final String condition; // Holds the condition of the phone (text)
  final int price; // Holds the price (whole number)
  final DateTime date; // Holds the date (date)
  final String source; // Holds the source (text)

  const PriceRecord({ // Constructor; its values are listed below
    required this.brand, // The phone brand (required)
    required this.model, // The phone model (required)
    required this.storage, // The storage size (required)
    required this.ptaStatus, // The PTA approval status (required)
    required this.condition, // The condition of the phone (required)
    required this.price, // The price (required)
    required this.date, // The date (required)
    required this.source, // The source (required)
  });

  factory PriceRecord.fromMap(Map<String, dynamic> m) { // Builds a price record from the file
    return PriceRecord( // Returns the record
      brand: m['brand'] as String, // Sets the phone brand
      model: m['model'] as String, // Sets the phone model
      storage: m['storage'] as String, // Sets the storage size
      ptaStatus: m['ptaStatus'] as String, // Sets the PTA approval status
      condition: m['condition'] as String, // Sets the condition of the phone
      price: (m['price'] as num).toInt(), // Sets the price
      date: DateTime.parse(m['date'] as String), // Reads the date
      source: m['source'] as String, // Reads the source
    );
  }
}

/// Loads price records from the bundled JSON asset.
class AssetPriceService implements PriceService { // One version of the price service
  @override // Replaces the version from the parent class
  Future<PriceEstimate> estimate(Listing listing) async { // Estimates the price from the file
    try { // Try this; errors are handled below
      final raw = await rootBundle.loadString( // Reads the file
        'assets/price_data.json', // The file with the prices
      );

      final data = jsonDecode(raw) as Map<String, dynamic>; // Turns the text into data
      final records = data['records'] as List; // The list of prices

      return estimatePrice( // Calculates the range
        listing, // Passes on the listing
        [ // The short details below the price
          for (final item in records) // Goes through the prices
            PriceRecord.fromMap( // Builds one record
              Map<String, dynamic>.from(item as Map), // From this data
            ),
        ],
        isSample: data['sample'] == true, // Whether the prices are only samples
      );
    } catch (_) { // If anything goes wrong
      return PriceEstimate.insufficientData( // Returns "unknown price"
        message: 'The price data could not be read.', // The message to show: 'The price data could not be read.'
      );
    }
  }
}

/// Minimum number of comparable records.
const int kMinComparables = 3; // At least 3 prices are needed

/// Ignore prices older than 180 days.
const Duration kMaxPriceAge = Duration(days: 180); // Prices older than 180 days do not count

const String kSamplePriceNotice = // The warning about sample prices
    'Sample prices for testing only. These are not real market prices.'; // The text of the warning

/// Estimates a fair price range using comparable phone records.
PriceEstimate estimatePrice( // Calculates a fair price range
  Listing listing, // Takes the listing
  List<PriceRecord> records, { // All known prices
  bool isSample = false, // Says: is sample; default: false
  DateTime? now, // The current time; tests can set it
}) { // Starts the function body
  final today = now ?? DateTime.now(); // Today, or a fixed date in tests

  final key = phoneKey(listing.brand, listing.model); // A simple key for the phone

  final samePhone = records.where((record) { // Keeps prices of the same phone
    final age = today.difference(record.date); // How old the price is

    return phoneKey(record.brand, record.model) == key && // Same brand and model, and
        _normalize(record.storage) == // the same storage
            _normalize(listing.storage) && // as the listing, and
        _normalize(record.ptaStatus) == // the same PTA status
            _normalize(listing.ptaStatus) && // as the listing, and
        !age.isNegative && // not in the future, and
        age <= kMaxPriceAge; // not too old
  }).toList(); // Turns the result into a list

  final step = kConditions.indexOf(listing.condition); // Position of the condition, best to worst

  List<PriceRecord> within(int steps) { // Prices with a similar condition
    return _withoutOutliers([ // Leaves out extreme prices
      for (final record in samePhone) // Goes through the prices
        if (step >= 0 && // Only when the condition is known, and
            (kConditions.indexOf(record.condition) - step).abs() <= // the difference in condition
                steps) // is small enough
          record, // Keeps this price
    ]);
  }

  var used = within(0); // First only the same condition

  final widened = used.length < kMinComparables; // Whether that was too few

  if (widened) { // When there were too few
    used = within(1); // Also accepts one step better or worse
  }

  if (used.length < kMinComparables) { // When there are still too few
    return PriceEstimate.insufficientData( // Returns "unknown price"
      message: [ // The message to show
        'There are not enough comparable prices for this phone to estimate a fair range.', // Tells the user why
        if (isSample) kSamplePriceNotice, // Adds the warning about sample prices
      ].join(' '), // Joins the sentences
    );
  }

  final prices = used.map((record) => record.price).toList() // Takes only the prices
    ..sort(); // Sorts them from low to high

  final notes = [ // Notes about the estimate
    if (widened) // When other conditions were used
      'Includes phones in slightly better or worse condition.', // Says so
    if (isSample) kSamplePriceNotice, // Adds the warning about sample prices
  ];

  return PriceEstimate( // Returns the estimate object
    minPrice: prices.first, // Sets the lowest price of the range
    maxPrice: prices.last, // Sets the highest price of the range
    comparableCount: used.length, // Sets how many prices were compared
    dataFreshness: _freshness(used), // Sets how recent the prices are
    hasEnoughData: true, // Whether there are enough prices: yes
    message: notes.isEmpty ? null : notes.join(' '), // The message to show
  );
}

/// Removes prices that are unusually far from the median.
List<PriceRecord> _withoutOutliers( // Leaves out extreme prices
  List<PriceRecord> records, // Takes the records
) { // Starts the function body
  if (records.length < kMinComparables) { // Too few prices to judge
    return records; // Returns them all
  }

  final sorted = records.map((record) => record.price).toList() // Takes only the prices
    ..sort(); // Sorts them from low to high

  final middle = sorted.length ~/ 2; // The middle position

  final median = sorted.length.isOdd // The middle price
      ? sorted[middle].toDouble() // With an odd number: the middle one
      : (sorted[middle - 1] + sorted[middle]) / 2; // Otherwise the average of the two in the middle

  return records.where((record) { // Keeps prices near the middle
    return record.price >= median * 0.6 && // At least 60% of it, and
        record.price <= median * 1.4; // at most 140% of it
  }).toList(); // Turns the result into a list
}

/// Creates a readable date range for the selected prices.
String _freshness(List<PriceRecord> records) { // Says from when the prices are
  const months = [ // Short names of the months
    'Jan', // Month 1
    'Feb', // Month 2
    'Mar', // Month 3
    'Apr', // Month 4
    'May', // Month 5
    'Jun', // Month 6
    'Jul', // Month 7
    'Aug', // Month 8
    'Sep', // Month 9
    'Oct', // Month 10
    'Nov', // Month 11
    'Dec', // Month 12
  ];

  final dates = records.map((record) => record.date).toList() // Takes only the dates
    ..sort(); // Sorts them from low to high

  String label(DateTime date) => // Writes a date as month and year
      '${months[date.month - 1]} ${date.year}'; // For example "Dec 2026"

  final from = label(dates.first); // The oldest month
  final to = label(dates.last); // The newest month

  return from == to // When both are the same
      ? 'Prices from $from' // names one month
      : 'Prices from $from to $to'; // otherwise names both
}

/// Normalizes text for consistent comparisons.
String _normalize(String value) { // Makes texts easy to compare
  return value.trim().toLowerCase().replaceAll( // No outer spaces and only small letters
        RegExp(r'\s+'), // Several spaces in a row
        ' ', // become one space
      );
}

/// Makes equivalent phone names match consistently.
///
/// Examples:
/// Samsung + Galaxy A52 = Samsung + A52
/// Redmi + 12 = Xiaomi + Redmi 12
/// Apple + iPhone 11 = iPhone + 11
String phoneKey(String brand, String model) { // Makes one key for different spellings of a phone
  final maker = _normalize(brand); // The brand in small letters

  var group = maker; // The group the brand belongs to

  if (maker == 'redmi' || maker == 'xiaomi') { // Redmi belongs to Xiaomi
    group = 'xiaomi'; // Uses the group Xiaomi
  } else if (maker == 'apple' || maker == 'iphone') { // iPhone belongs to Apple
    group = 'apple'; // Uses the group Apple
  } else if (maker == 'samsung' || maker == 'galaxy') { // Galaxy belongs to Samsung
    group = 'samsung'; // Uses the group Samsung
  }

  var name = model.toLowerCase().replaceAll('+', ' plus '); // The model in small letters; "+" becomes "plus"

  // Remove common manufacturer and model-family prefixes.
  name = name.replaceAll( // Removes words from the model
    RegExp( // The words to remove
      r'\b(?:apple|iphone|samsung|galaxy|xiaomi|redmi)\b', // Brand and family names
      caseSensitive: false, // Capital letters do not matter
    ),
    ' ', // become one space
  );

  // Remove the maker name for other brands too.
  if (![ // For all brands except these
    'redmi', // Xiaomi's second brand
    'xiaomi', // Already handled above
    'apple', // Already handled above
    'iphone', // Already handled above
    'samsung', // Already handled above
    'galaxy', // Already handled above
  ].contains(maker)) { // Checks whether the brand is in the list
    name = name.replaceAll( // Removes words from the model
      RegExp( // The words to remove
        '\\b${RegExp.escape(maker)}\\b', // The brand name as a whole word
        caseSensitive: false, // Capital letters do not matter
      ),
      ' ', // become one space
    );
  }

  final normalizedName = name.replaceAll( // Removes everything else
    RegExp(r'[^a-z0-9]'), // All except letters and digits
    '', // Replaces it with nothing
  );

  return '$group|$normalizedName'; // Joins group and model
}
