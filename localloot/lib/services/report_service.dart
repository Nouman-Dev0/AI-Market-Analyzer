import '../models/deal_report.dart'; // Imports the deal report data model
import '../models/listing.dart'; // Imports the listing data model

/// CONTRACT for the AI duo: send the listing's photos and details to the
/// vision model, run the price estimator and the rule engine, and return the
/// report. If anything fails, throw Exception('Plain message'). Never invent
/// a report when the AI call fails.
abstract class ReportService { // Lists what every report service must be able to do
  Future<DealReport> getReport(Listing listing); // Makes the report for a phone
}
