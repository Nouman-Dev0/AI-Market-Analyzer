/// Whether the AI could look at the listing's photos.
enum ImageStatus { // The possible values of image status
  /// Every photo was analysed.
  analyzed, // All photos were checked

  /// Some photos were skipped (too many, too large or not readable).
  partial, // Only some photos could be checked

  /// No photo was analysed. The result is based on the listing text only.
  unavailable, // No photo could be checked
}

/// What the AI noticed about one listing. Observations only: the price range
/// and the verdict in DealReport come from the price estimator and rule engine.
///
/// See analyzer_service.dart for the rules.
class AiAnalysis { // Defines the type "AI analysis"
  final String listingId; // Holds the listing's id (text)
  final ImageStatus imageStatus; // Holds whether the photos could be checked
  final int imagesAnalyzed; // Holds the number of photos checked (whole number)
  final bool photosShowPhone; // false without photos, or when none shows a phone
  final List<String> visibleObservations; // always empty without photos
  final List<String> possibleMismatches; // Holds possible contradictions (list of texts)
  final List<String> unverifiedClaims; // Holds claims that cannot be confirmed (list of texts)
  final List<String> suggestedChecks; // Holds things to check in person (list of texts)

  /// The backend allows 8 items of 300 characters. Masking personal details
  /// afterwards can make an item a little longer, so the text limit is looser.
  static const maxItems = 8; // Most items accepted in one list
  static const maxItemLength = 500; // Longest item accepted

  const AiAnalysis({ // Constructor; its values are listed below
    required this.listingId, // The listing's id (required)
    required this.imageStatus, // Whether the photos could be checked (required)
    required this.imagesAnalyzed, // The number of photos checked (required)
    required this.photosShowPhone, // Whether a photo shows a phone (required)
    required this.visibleObservations, // What the photos show (required)
    required this.possibleMismatches, // Possible contradictions (required)
    required this.unverifiedClaims, // Claims that cannot be confirmed (required)
    required this.suggestedChecks, // Things to check in person (required)
  });

  /// Reads the analyzeListing response. Throws [FormatException] when anything
  /// is missing or wrong, so a broken response never looks like a clean result.
  factory AiAnalysis.fromResponse(Object? data, {required String listingId}) { // Builds the object from the server's answer
    if (data is! Map) throw const FormatException('response is not a map'); // Refuses an answer in the wrong format
    if (data['listingId'] != listingId) throw const FormatException('wrong listingId'); // Refuses an answer about another listing

    final imageStatus = ImageStatus.values.asNameMap()[data['imageStatus']]; // Turns the status text into a known value
    if (imageStatus == null) throw const FormatException('bad imageStatus'); // Refuses an unknown status

    final imagesAnalyzed = data['imagesAnalyzed']; // Reads how many photos were checked
    if (imagesAnalyzed is! int || imagesAnalyzed < 0) { // It must be a number that is not negative
      throw const FormatException('bad imagesAnalyzed'); // Stops with this error
    }
    if ((imagesAnalyzed == 0) != (imageStatus == ImageStatus.unavailable)) { // The number and the status must agree
      throw const FormatException('imagesAnalyzed does not match imageStatus'); // Stops with this error
    }

    final photosShowPhone = data['photosShowPhone']; // Reads whether a photo shows a phone
    if (photosShowPhone is! bool || (photosShowPhone && imagesAnalyzed == 0)) { // It must be yes or no, and needs at least one photo
      throw const FormatException('bad photosShowPhone'); // Stops with this error
    }

    final analysis = AiAnalysis( // Creates the checked result
      listingId: listingId, // Passes on the listing's id
      imageStatus: imageStatus, // Passes on whether the photos could be checked
      imagesAnalyzed: imagesAnalyzed, // Passes on the number of photos checked
      photosShowPhone: photosShowPhone, // Passes on whether a photo shows a phone
      visibleObservations: _readList(data, 'visibleObservations'), // Sets what the photos show
      possibleMismatches: _readList(data, 'possibleMismatches'), // Sets possible contradictions
      unverifiedClaims: _readList(data, 'unverifiedClaims'), // Sets claims that cannot be confirmed
      suggestedChecks: _readList(data, 'suggestedChecks'), // Sets things to check in person
    );
    if (imagesAnalyzed == 0 && analysis.visibleObservations.isNotEmpty) { // Without photos there can be no photo observations
      throw const FormatException('visual observations without photos'); // Stops with this error
    }
    if (analysis.visibleObservations.isEmpty && // If there are no photo observations,
        analysis.possibleMismatches.isEmpty && // and no mismatches,
        analysis.unverifiedClaims.isEmpty && // and no unverified claims,
        analysis.suggestedChecks.isEmpty) { // and no suggested checks, the answer is useless
      throw const FormatException('empty analysis'); // Stops with this error
    }
    return analysis; // Returns the checked result
  }

  static List<String> _readList(Map<Object?, Object?> data, String key) { // Reads one list from the answer and checks it
    final value = data[key]; // Gets the value for this name
    if (value is! List || value.length > maxItems) throw FormatException('bad $key'); // Refuses something that is not a short list
    if (value.any((item) => // Looks for a bad item
        item is! String || item.trim().isEmpty || item.length > maxItemLength)) { // Not text, empty, or too long
      throw FormatException('bad item in $key'); // Stops with this error
    }
    return List.unmodifiable(value.cast<String>()); // Returns a list that cannot be changed
  }
}
