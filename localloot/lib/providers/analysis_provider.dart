import '../models/deal_report.dart'; // Imports the deal report data model
import '../models/listing.dart'; // Imports the listing data model
import '../services/service_registry.dart'; // Imports the service registry

/// Deal Reports for the report screen. Each one costs money and counts against
/// the user's daily limit, so asking again while one is running joins it.
///
/// Not a ChangeNotifier: the screen follows the returned future, which stays
/// safe when the user leaves before it completes.
class AnalysisProvider { // Defines the type "analysis provider"
  final _running = <String, Future<DealReport>>{}; // Reports being made now, by listing id
  String? _userId; // Holds the user id (text, may be empty)

  /// Called when a different person signs in or out: never share a request
  /// between accounts.
  void onUserChanged(String? id) { // Runs when someone logs in or out
    if (id == _userId) return; // Nothing to do for the same user
    _userId = id; // Remembers the new user
    _running.clear(); // Forgets the previous user's reports
  }

  /// Finished reports and errors are not kept, so this also works as a retry.
  Future<DealReport> report(Listing listing) { // Gets the report of a listing
    final running = _running[listing.id]; // Looks for a report already being made
    if (running != null) return running; // Uses it, so the AI is not asked twice

    late final Future<DealReport> request; // Holds the request
    request = _request(listing).whenComplete(() { // Starts a new report; runs this when it ends
      // After a user change this may already be someone else's request.
      if (identical(_running[listing.id], request)) _running.remove(listing.id); // Removes it from the list of running reports
    });
    return _running[listing.id] = request; // Remembers and returns the new request
  }

  // async, so that an error thrown straight away also ends up in the future.
  Future<DealReport> _request(Listing listing) async => ServiceRegistry.reports.getReport(listing); // Asks the report service to make it
}
