
import 'package:image_picker/image_picker.dart';

import '../core/constants.dart';
import 'app_user.dart';

enum ListingStatus { active, sold }

/// A phone for sale. Dates are stored as milliseconds so the storage duo can
/// convert to and from Firestore Timestamps however they like.
class Listing {
  final String id;
  final String sellerId;
  final String sellerName;
  final String sellerCity;
  final String sellerPhone; // only revealed on the product page after Call/WhatsApp is tapped

  // compulsory
  final String brand;
  final String model;
  final String storage;
  final String ptaStatus;
  final String ageRange;
  final int askingPrice;
  final String condition;
  final String knownDefects; // "None" when the seller says there are none
  final String description;
  final List<String> photoUrls;
  final List<String> paymentPreferences;

  // optional
  final String? ram;
  final int? originalPrice;
  final int? batteryHealth;
  final List<String> accessories;
  final String? warranty;
  final String? repairHistory;
  final String? reasonForSelling;

  final ListingStatus status;
  final DateTime createdAt;

  const Listing({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.sellerCity,
    required this.sellerPhone,
    required this.brand,
    required this.model,
    required this.storage,
    required this.ptaStatus,
    required this.ageRange,
    required this.askingPrice,
    required this.condition,
    required this.knownDefects,
    required this.description,
    required this.photoUrls,
    required this.paymentPreferences,
    this.ram,
    this.originalPrice,
    this.batteryHealth,
    this.accessories = const [],
    this.warranty,
    this.repairHistory,
    this.reasonForSelling,
    this.status = ListingStatus.active,
    required this.createdAt,
  });

  String get title {
    final base = '$brand $model'.trim();
    return storage.isEmpty ? base : '$base $storage';
  }

  bool get hasBoxAndCharger => accessories.contains('Box') && accessories.contains('Charger');

  Map<String, dynamic> toMap() => {
        'sellerId': sellerId,
        'sellerName': sellerName,
        'sellerCity': sellerCity,
        'sellerPhone': sellerPhone,
        'brand': brand,
        'model': model,
        'storage': storage,
        'ptaStatus': ptaStatus,
        'ageRange': ageRange,
        'askingPrice': askingPrice,
        'condition': condition,
        'knownDefects': knownDefects,
        'description': description,
        'photoUrls': photoUrls,
        'paymentPreferences': paymentPreferences,
        'ram': ram,
        'originalPrice': originalPrice,
        'batteryHealth': batteryHealth,
        'accessories': accessories,
        'warranty': warranty,
        'repairHistory': repairHistory,
        'reasonForSelling': reasonForSelling,
        'status': status.name,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Listing.fromMap(Map<String, dynamic> m, String id) => Listing(
        id: id,
        sellerId: (m['sellerId'] ?? '') as String,
        sellerName: (m['sellerName'] ?? '') as String,
        sellerCity: (m['sellerCity'] ?? '') as String,
        sellerPhone: (m['sellerPhone'] ?? '') as String,
        brand: (m['brand'] ?? '') as String,
        model: (m['model'] ?? '') as String,
        storage: (m['storage'] ?? '') as String,
        ptaStatus: (m['ptaStatus'] ?? '') as String,
        ageRange: (m['ageRange'] ?? '') as String,
        askingPrice: (m['askingPrice'] ?? 0) as int,
        condition: (m['condition'] ?? '') as String,
        knownDefects: (m['knownDefects'] ?? 'None') as String,
        description: (m['description'] ?? '') as String,
        photoUrls: List<String>.from(m['photoUrls'] ?? const []),
        paymentPreferences: List<String>.from(m['paymentPreferences'] ?? const []),
        ram: m['ram'] as String?,
        originalPrice: m['originalPrice'] as int?,
        batteryHealth: m['batteryHealth'] as int?,
        accessories: List<String>.from(m['accessories'] ?? const []),
        warranty: m['warranty'] as String?,
        repairHistory: m['repairHistory'] as String?,
        reasonForSelling: m['reasonForSelling'] as String?,
        status: ListingStatus.values.byName((m['status'] ?? 'active') as String),
        createdAt: DateTime.fromMillisecondsSinceEpoch((m['createdAt'] ?? 0) as int),
      );
}

/// The Sell form fills this in step by step. It also works out the
/// "listing strength" shown at the top of the form.
class ListingDraft {
  String brand = '';
  String model = '';
  String storage = '';
  String ptaStatus = '';
  String ageRange = '';
  String condition = '';
  int? askingPrice;
  bool noDefects = false;
  String defects = '';
  String description = '';
  List<String> paymentPreferences = ['Cash on meeting'];

  // optional
  String ram = '';
  int? originalPrice;
  int? batteryHealth;
  List<String> accessories = [];
  String warranty = '';
  String repairHistory = '';
  String reasonForSelling = '';

  // photos: already uploaded (when editing) + newly picked from the phone
  List<String> existingPhotoUrls = [];
  List<XFile> newPhotos = [];

  bool aiConsent = false;

  int get photoCount => existingPhotoUrls.length + newPhotos.length;
  String get knownDefects => noDefects ? 'None' : defects.trim();

  List<bool> get _compulsoryChecks => [
        brand.isNotEmpty,
        model.trim().isNotEmpty,
        storage.isNotEmpty,
        ptaStatus.isNotEmpty,
        ageRange.isNotEmpty,
        askingPrice != null,
        condition.isNotEmpty,
        noDefects || defects.trim().isNotEmpty,
        description.trim().isNotEmpty,
        photoCount >= kMinPhotos,
      ];

  List<MapEntry<bool, String>> get _optionalChecks => [
        MapEntry(ram.isNotEmpty, 'Add RAM to give buyers more to go on.'),
        MapEntry(originalPrice != null, 'Add the original purchase price.'),
        MapEntry(batteryHealth != null, 'Add battery health to give buyers more to go on.'),
        MapEntry(accessories.isNotEmpty, 'List what comes in the box.'),
        MapEntry(warranty.trim().isNotEmpty, 'Mention any warranty that is left.'),
        MapEntry(repairHistory.trim().isNotEmpty, 'Say whether the phone was ever repaired.'),
        MapEntry(reasonForSelling.trim().isNotEmpty, 'Tell buyers why you are selling.'),
        MapEntry(photoCount > kMinPhotos, 'Extra photos build trust. You can add up to $kMaxPhotos.'),
      ];

  /// 0 to 100. Compulsory fields are worth up to 50, optional ones the other 50.
  double get strength {
    final c = _compulsoryChecks.where((x) => x).length / _compulsoryChecks.length;
    final o = _optionalChecks.where((e) => e.key).length / _optionalChecks.length;
    return (c * 50) + (o * 50);
  }

  /// The next optional detail worth adding, or null when everything is filled in.
  String? get nextTip {
    for (final e in _optionalChecks) {
      if (!e.key) return e.value;
    }
    return null;
  }

  Listing toListing(
    AppUser seller, {
    String id = '',
    DateTime? createdAt,
    ListingStatus status = ListingStatus.active,
  }) {
    return Listing(
      id: id,
      sellerId: seller.id,
      sellerName: seller.fullName,
      sellerCity: seller.city,
      sellerPhone: seller.phone,
      brand: brand,
      model: model.trim(),
      storage: storage,
      ptaStatus: ptaStatus,
      ageRange: ageRange,
      askingPrice: askingPrice ?? 0,
      condition: condition,
      knownDefects: knownDefects,
      description: description.trim(),
      photoUrls: List<String>.from(existingPhotoUrls),
      paymentPreferences: List<String>.from(paymentPreferences),
      ram: ram.isEmpty ? null : ram,
      originalPrice: originalPrice,
      batteryHealth: batteryHealth,
      accessories: List<String>.from(accessories),
      warranty: warranty.trim().isEmpty ? null : warranty.trim(),
      repairHistory: repairHistory.trim().isEmpty ? null : repairHistory.trim(),
      reasonForSelling: reasonForSelling.trim().isEmpty ? null : reasonForSelling.trim(),
      status: status,
      createdAt: createdAt ?? DateTime.now(),
    );
  }

  ListingDraft();

  factory ListingDraft.fromListing(Listing l) {
    final d = ListingDraft()
      ..brand = l.brand
      ..model = l.model
      ..storage = l.storage
      ..ptaStatus = l.ptaStatus
      ..ageRange = l.ageRange
      ..condition = l.condition
      ..askingPrice = l.askingPrice
      ..noDefects = l.knownDefects == 'None'
      ..defects = l.knownDefects == 'None' ? '' : l.knownDefects
      ..description = l.description
      ..paymentPreferences = List<String>.from(l.paymentPreferences)
      ..ram = l.ram ?? ''
      ..originalPrice = l.originalPrice
      ..batteryHealth = l.batteryHealth
      ..accessories = List<String>.from(l.accessories)
      ..warranty = l.warranty ?? ''
      ..repairHistory = l.repairHistory ?? ''
      ..reasonForSelling = l.reasonForSelling ?? ''
      ..existingPhotoUrls = List<String>.from(l.photoUrls)
      ..aiConsent = true;
    return d;
  }
}

enum ListingSort { newest, priceLow, priceHigh }

/// What the Home screen asks the backend for. All filters combine with AND.
class ListingFilter {
  String query = '';
  String? brand;
  int? minPrice;
  int? maxPrice;
  String? city;
  String? storage;
  String? ptaStatus;
  String? condition;
  String? ageRange;
  bool hasBoxAndCharger = false;
  ListingSort sort = ListingSort.newest;

  bool get hasActiveFilters =>
      query.isNotEmpty ||
      brand != null ||
      minPrice != null ||
      maxPrice != null ||
      city != null ||
      storage != null ||
      ptaStatus != null ||
      condition != null ||
      ageRange != null ||
      hasBoxAndCharger;

  void reset() {
    query = '';
    brand = null;
    minPrice = null;
    maxPrice = null;
    city = null;
    storage = null;
    ptaStatus = null;
    condition = null;
    ageRange = null;
    hasBoxAndCharger = false;
    sort = ListingSort.newest;
  }

  ListingFilter copy() => ListingFilter()
    ..query = query
    ..brand = brand
    ..minPrice = minPrice
    ..maxPrice = maxPrice
    ..city = city
    ..storage = storage
    ..ptaStatus = ptaStatus
    ..condition = condition
    ..ageRange = ageRange
    ..hasBoxAndCharger = hasBoxAndCharger
    ..sort = sort;
}
