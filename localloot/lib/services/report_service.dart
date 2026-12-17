import '../models/deal_report.dart';
import '../models/listing.dart';

/// CONTRACT for the AI duo: send the listing's photos and details to the
/// vision model, run the price estimator and the rule engine, and return the
/// report. If anything fails, throw Exception('Plain message'). Never invent
/// a report when the AI call fails.
abstract class ReportService {
  Future<DealReport> getReport(Listing listing);
}
