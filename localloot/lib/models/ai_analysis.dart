/// Whether the AI could look at the listing's photos.
enum ImageStatus {
  /// Every photo was analysed.
  analyzed,

  /// Some photos were skipped (too many, too large or not readable).
  partial,

  /// No photo was analysed. The result is based on the listing text only.
  unavailable,
}

/// What the AI noticed about one listing. Observations only: the price range
/// and the verdict in DealReport come from the price estimator and rule engine.
///
/// See analyzer_service.dart for the rules.
class AiAnalysis {
  final String listingId;
  final ImageStatus imageStatus;
  final int imagesAnalyzed;
  final bool photosShowPhone; // false without photos, or when none shows a phone
  final List<String> visibleObservations; // always empty without photos
  final List<String> possibleMismatches;
  final List<String> unverifiedClaims;
  final List<String> suggestedChecks;

  /// The backend allows 8 items of 300 characters. Masking personal details
  /// afterwards can make an item a little longer, so the text limit is looser.
  static const maxItems = 8;
  static const maxItemLength = 500;

  const AiAnalysis({
    required this.listingId,
    required this.imageStatus,
    required this.imagesAnalyzed,
    required this.photosShowPhone,
    required this.visibleObservations,
    required this.possibleMismatches,
    required this.unverifiedClaims,
    required this.suggestedChecks,
  });

  /// Reads the analyzeListing response. Throws [FormatException] when anything
  /// is missing or wrong, so a broken response never looks like a clean result.
  factory AiAnalysis.fromResponse(Object? data, {required String listingId}) {
    if (data is! Map) throw const FormatException('response is not a map');
    if (data['listingId'] != listingId) throw const FormatException('wrong listingId');

    final imageStatus = ImageStatus.values.asNameMap()[data['imageStatus']];
    if (imageStatus == null) throw const FormatException('bad imageStatus');

    final imagesAnalyzed = data['imagesAnalyzed'];
    if (imagesAnalyzed is! int || imagesAnalyzed < 0) {
      throw const FormatException('bad imagesAnalyzed');
    }
    if ((imagesAnalyzed == 0) != (imageStatus == ImageStatus.unavailable)) {
      throw const FormatException('imagesAnalyzed does not match imageStatus');
    }

    final photosShowPhone = data['photosShowPhone'];
    if (photosShowPhone is! bool || (photosShowPhone && imagesAnalyzed == 0)) {
      throw const FormatException('bad photosShowPhone');
    }

    final analysis = AiAnalysis(
      listingId: listingId,
      imageStatus: imageStatus,
      imagesAnalyzed: imagesAnalyzed,
      photosShowPhone: photosShowPhone,
      visibleObservations: _readList(data, 'visibleObservations'),
      possibleMismatches: _readList(data, 'possibleMismatches'),
      unverifiedClaims: _readList(data, 'unverifiedClaims'),
      suggestedChecks: _readList(data, 'suggestedChecks'),
    );
    if (imagesAnalyzed == 0 && analysis.visibleObservations.isNotEmpty) {
      throw const FormatException('visual observations without photos');
    }
    if (analysis.visibleObservations.isEmpty &&
        analysis.possibleMismatches.isEmpty &&
        analysis.unverifiedClaims.isEmpty &&
        analysis.suggestedChecks.isEmpty) {
      throw const FormatException('empty analysis');
    }
    return analysis;
  }

  static List<String> _readList(Map<Object?, Object?> data, String key) {
    final value = data[key];
    if (value is! List || value.length > maxItems) throw FormatException('bad $key');
    if (value.any((item) =>
        item is! String || item.trim().isEmpty || item.length > maxItemLength)) {
      throw FormatException('bad item in $key');
    }
    return List.unmodifiable(value.cast<String>());
  }
}
