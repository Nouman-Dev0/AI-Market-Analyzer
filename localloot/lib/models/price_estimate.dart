
/// Stores the result of a phone's market price comparison.
class PriceEstimate {
  final int? minPrice;
  final int? maxPrice;
  final int comparableCount;
  final String dataFreshness;
  final bool hasEnoughData;
  final String? message;

  const PriceEstimate({
    required this.minPrice,
    required this.maxPrice,
    required this.comparableCount,
    required this.dataFreshness,
    required this.hasEnoughData,
    this.message,
  });

  /// Whether a valid estimated price range is available.
  bool get isAvailable =>
      minPrice != null &&
      maxPrice != null &&
      comparableCount > 0;

  /// Average of the estimated minimum and maximum prices.
  int? get averagePrice {
    if (!isAvailable) return null;

    return ((minPrice! + maxPrice!) / 2).round();
  }

  /// Creates a result when there is not enough market data.
  factory PriceEstimate.insufficientData({
    String message = 'Not enough comparable market data available.',
    String dataFreshness = 'Unavailable',
  }) {
    return PriceEstimate(
      minPrice: null,
      maxPrice: null,
      comparableCount: 0,
      dataFreshness: dataFreshness,
      hasEnoughData: false,
      message: message,
    );
  }
}
