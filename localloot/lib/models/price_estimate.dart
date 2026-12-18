
/// Stores the result of a phone's market price comparison.
class PriceEstimate { // Defines the type "price estimate"
  final int? minPrice; // Holds the lowest price of the range (whole number, may be empty)
  final int? maxPrice; // Holds the highest price of the range (whole number, may be empty)
  final int comparableCount; // Holds how many prices were compared (whole number)
  final String dataFreshness; // Holds how recent the prices are (text)
  final bool hasEnoughData; // Whether there are enough prices
  final String? message; // Holds the message (text, may be empty)

  const PriceEstimate({ // Constructor; its values are listed below
    required this.minPrice, // The lowest price of the range (required)
    required this.maxPrice, // The highest price of the range (required)
    required this.comparableCount, // How many prices were compared (required)
    required this.dataFreshness, // How recent the prices are (required)
    required this.hasEnoughData, // Whether there are enough prices (required)
    this.message, // The message (optional)
  });

  /// Whether a valid estimated price range is available.
  bool get isAvailable => // Whether there is a price range to show
      minPrice != null && // The lowest price of the range is set, and
      maxPrice != null && // The highest price of the range is set, and
      comparableCount > 0; // and at least one price was compared

  /// Average of the estimated minimum and maximum prices.
  int? get averagePrice { // The middle of the price range
    if (!isAvailable) return null; // Nothing when there is no range

    return ((minPrice! + maxPrice!) / 2).round(); // Adds both ends and halves the sum
  }

  /// Creates a result when there is not enough market data.
  factory PriceEstimate.insufficientData({ // Creates an "unknown price" result
    String message = 'Not enough comparable market data available.', // Takes the message; default: 'Not enough comparable market data available.'
    String dataFreshness = 'Unavailable', // Takes how recent the prices are; default: 'Unavailable'
  }) { // Starts the function body
    return PriceEstimate( // Returns the estimate object
      minPrice: null, // The lowest price of the range: none
      maxPrice: null, // The highest price of the range: none
      comparableCount: 0, // How many prices were compared: 0
      dataFreshness: dataFreshness, // Passes on how recent the prices are
      hasEnoughData: false, // Whether there are enough prices: no
      message: message, // The message to show
    );
  }
}
