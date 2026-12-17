import '../models/deal_report.dart';
import '../models/listing.dart';
import '../services/service_registry.dart';

/// Deal Reports for the report screen. Each one costs money and counts against
/// the user's daily limit, so asking again while one is running joins it.
///
/// Not a ChangeNotifier: the screen follows the returned future, which stays
/// safe when the user leaves before it completes.
class AnalysisProvider {
  final _running = <String, Future<DealReport>>{};
  String? _userId;

  /// Called when a different person signs in or out: never share a request
  /// between accounts.
  void onUserChanged(String? id) {
    if (id == _userId) return;
    _userId = id;
    _running.clear();
  }

  /// Finished reports and errors are not kept, so this also works as a retry.
  Future<DealReport> report(Listing listing) {
    final running = _running[listing.id];
    if (running != null) return running;

    late final Future<DealReport> request;
    request = _request(listing).whenComplete(() {
      // After a user change this may already be someone else's request.
      if (identical(_running[listing.id], request)) _running.remove(listing.id);
    });
    return _running[listing.id] = request;
  }

  // async, so that an error thrown straight away also ends up in the future.
  Future<DealReport> _request(Listing listing) async => ServiceRegistry.reports.getReport(listing);
}
