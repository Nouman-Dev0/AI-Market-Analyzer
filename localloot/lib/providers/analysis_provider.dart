import '../models/ai_analysis.dart';
import '../models/listing.dart';
import '../models/price_estimate.dart';
import '../services/service_registry.dart';

/// AI observations for the report screen; only this class talks to the
/// AiAnalysisService. Each request costs money and counts against the user's
/// daily limit, so asking again while one is running joins that request.
///
/// Not a ChangeNotifier: the screen follows the returned future, which stays
/// safe when the user leaves before it completes.
class AnalysisProvider {
  final _running = <String, Future<AiAnalysis>>{};
  String? _userId;

  /// Called when a different person signs in or out: never share a request
  /// between accounts.
  void onUserChanged(String? id) {
    if (id == _userId) return;
    _userId = id;
    _running.clear();
  }

  /// Finished results and errors are not kept, so this also works as a retry.
  Future<AiAnalysis> analyze(String listingId) {
    final running = _running[listingId];
    if (running != null) return running;

    late final Future<AiAnalysis> request;
    request = _request(listingId).whenComplete(() {
      // After a user change this may already be someone else's request.
      if (identical(_running[listingId], request)) _running.remove(listingId);
    });
    return _running[listingId] = request;
  }

  /// Calculated in the app from reviewed prices, never by the AI.
  Future<PriceEstimate> estimatePrice(Listing listing) => ServiceRegistry.prices.estimate(listing);

  // async, so that an error thrown straight away also ends up in the future.
  Future<AiAnalysis> _request(String listingId) async =>
      ServiceRegistry.analysis.analyzeListing(listingId);
}
