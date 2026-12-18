
import 'package:image_picker/image_picker.dart'; // Imports the camera and gallery picker

import '../core/constants.dart'; // Imports the constants
import 'app_user.dart'; // Imports the app user

enum ListingStatus { active, sold } // The possible values of listing status

/// A phone for sale. Dates are stored as milliseconds so the storage duo can
/// convert to and from Firestore Timestamps however they like.
///
/// The seller's phone number is not here: everybody can read listings. Buyers
/// get it through ContactService.
class Listing { // Defines the type "listing"
  final String id; // Holds the unique id (text)
  final String sellerId; // Holds the seller's user id (text)
  final String sellerName; // Holds the seller's name (text)
  final String sellerCity; // Holds the seller's city (text)

  // compulsory
  final String brand; // Holds the phone brand (text)
  final String model; // Holds the phone model (text)
  final String storage; // Holds the storage size (text)
  final String ptaStatus; // Holds the PTA approval status (text)
  final String ageRange; // Holds how old the phone is (text)
  final int askingPrice; // Holds the price the seller asks (whole number)
  final String condition; // Holds the condition of the phone (text)
  final String knownDefects; // "None" when the seller says there are none
  final String description; // Holds the seller's description (text)
  final List<String> photoUrls; // Holds the photo links (list of texts)
  final List<String> paymentPreferences; // Holds the accepted payment methods (list of texts)

  // optional
  final String? ram; // Holds the RAM size (text, may be empty)
  final int? originalPrice; // Holds the price when new (whole number, may be empty)
  final int? batteryHealth; // Holds the battery health in percent (whole number, may be empty)
  final List<String> accessories; // Holds the included accessories (list of texts)
  final String? warranty; // Holds the warranty details (text, may be empty)
  final String? repairHistory; // Holds past repairs (text, may be empty)
  final String? reasonForSelling; // Holds why it is being sold (text, may be empty)

  final ListingStatus status; // Holds the current status
  final DateTime createdAt; // Holds when it was created (date)

  const Listing({ // Constructor; its values are listed below
    required this.id, // The unique id (required)
    required this.sellerId, // The seller's user id (required)
    required this.sellerName, // The seller's name (required)
    required this.sellerCity, // The seller's city (required)
    required this.brand, // The phone brand (required)
    required this.model, // The phone model (required)
    required this.storage, // The storage size (required)
    required this.ptaStatus, // The PTA approval status (required)
    required this.ageRange, // How old the phone is (required)
    required this.askingPrice, // The price the seller asks (required)
    required this.condition, // The condition of the phone (required)
    required this.knownDefects, // The defects the seller lists (required)
    required this.description, // The seller's description (required)
    required this.photoUrls, // The photo links (required)
    required this.paymentPreferences, // The accepted payment methods (required)
    this.ram, // The RAM size (optional)
    this.originalPrice, // The price when new (optional)
    this.batteryHealth, // The battery health in percent (optional)
    this.accessories = const [], // The included accessories; default: []
    this.warranty, // The warranty details (optional)
    this.repairHistory, // Past repairs (optional)
    this.reasonForSelling, // Why it is being sold (optional)
    this.status = ListingStatus.active, // The current status; default: ListingStatus.active
    required this.createdAt, // When it was created (required)
  });

  String get title { // The name shown for the phone
    final base = '$brand $model'.trim(); // Joins brand and model
    return storage.isEmpty ? base : '$base $storage'; // Adds the storage size when it is known
  }

  bool get hasBoxAndCharger => accessories.contains('Box') && accessories.contains('Charger'); // Whether both box and charger are included

  Map<String, dynamic> toMap() => { // Turns the user into data for the database
        'sellerId': sellerId, // Passes on the seller's user id
        'sellerName': sellerName, // Passes on the seller's name
        'sellerCity': sellerCity, // Passes on the seller's city
        'brand': brand, // Passes on the phone brand
        'model': model, // Passes on the phone model
        'storage': storage, // Passes on the storage size
        'ptaStatus': ptaStatus, // Passes on the PTA approval status
        'ageRange': ageRange, // Passes on how old the phone is
        'askingPrice': askingPrice, // Passes on the price the seller asks
        'condition': condition, // Passes on the condition of the phone
        'knownDefects': knownDefects, // Passes on the defects the seller lists
        'description': description, // Passes on the seller's description
        'photoUrls': photoUrls, // Passes on the photo links
        'paymentPreferences': paymentPreferences, // Passes on the accepted payment methods
        'ram': ram, // Passes on the RAM size
        'originalPrice': originalPrice, // Passes on the price when new
        'batteryHealth': batteryHealth, // Passes on the battery health in percent
        'accessories': accessories, // Passes on the included accessories
        'warranty': warranty, // Passes on the warranty details
        'repairHistory': repairHistory, // Passes on past repairs
        'reasonForSelling': reasonForSelling, // Passes on why it is being sold
        'status': status.name, // Sets the current status
        'createdAt': createdAt.millisecondsSinceEpoch, // Sets when it was created
      };

  factory Listing.fromMap(Map<String, dynamic> m, String id) => Listing( // Builds a listing from database data
        id: id, // Passes on the unique id
        sellerId: (m['sellerId'] ?? '') as String, // Sets the seller's user id
        sellerName: (m['sellerName'] ?? '') as String, // Sets the seller's name
        sellerCity: (m['sellerCity'] ?? '') as String, // Sets the seller's city
        brand: (m['brand'] ?? '') as String, // Sets the phone brand
        model: (m['model'] ?? '') as String, // Sets the phone model
        storage: (m['storage'] ?? '') as String, // Sets the storage size
        ptaStatus: (m['ptaStatus'] ?? '') as String, // Sets the PTA approval status
        ageRange: (m['ageRange'] ?? '') as String, // Sets how old the phone is
        askingPrice: (m['askingPrice'] ?? 0) as int, // Sets the price the seller asks
        condition: (m['condition'] ?? '') as String, // Sets the condition of the phone
        knownDefects: (m['knownDefects'] ?? 'None') as String, // Sets the defects the seller lists
        description: (m['description'] ?? '') as String, // Sets the seller's description
        photoUrls: List<String>.from(m['photoUrls'] ?? const []), // Sets the photo links
        paymentPreferences: List<String>.from(m['paymentPreferences'] ?? const []), // Sets the accepted payment methods
        ram: m['ram'] as String?, // Sets the RAM size
        originalPrice: m['originalPrice'] as int?, // Sets the price when new
        batteryHealth: m['batteryHealth'] as int?, // Sets the battery health in percent
        accessories: List<String>.from(m['accessories'] ?? const []), // Sets the included accessories
        warranty: m['warranty'] as String?, // Sets the warranty details
        repairHistory: m['repairHistory'] as String?, // Sets past repairs
        reasonForSelling: m['reasonForSelling'] as String?, // Sets why it is being sold
        status: ListingStatus.values.byName((m['status'] ?? 'active') as String), // Sets the current status
        createdAt: DateTime.fromMillisecondsSinceEpoch((m['createdAt'] ?? 0) as int), // Sets when it was created
      );
}

/// The Sell form fills this in step by step. It also works out the
/// "listing strength" shown at the top of the form.
class ListingDraft { // Defines the type "listing draft"
  String brand = ''; // The phone brand; starts empty
  String model = ''; // The phone model; starts empty
  String storage = ''; // The storage size; starts empty
  String ptaStatus = ''; // The PTA approval status; starts empty
  String ageRange = ''; // How old the phone is; starts empty
  String condition = ''; // The condition of the phone; starts empty
  int? askingPrice; // Holds the price the seller asks (whole number, may be empty)
  bool noDefects = false; // Whether the seller ticked "no defects"
  String defects = ''; // The defects; starts empty
  String description = ''; // The seller's description; starts empty
  List<String> paymentPreferences = ['Cash on meeting']; // Cash on meeting is chosen at the start

  // optional
  String ram = ''; // The RAM size; starts empty
  int? originalPrice; // Holds the price when new (whole number, may be empty)
  int? batteryHealth; // Holds the battery health in percent (whole number, may be empty)
  List<String> accessories = []; // The included accessories; starts empty
  String warranty = ''; // The warranty details; starts empty
  String repairHistory = ''; // Past repairs; starts empty
  String reasonForSelling = ''; // Why it is being sold; starts empty

  // photos: already uploaded (when editing) + newly picked from the phone
  List<String> existingPhotoUrls = []; // Photos that are already uploaded
  List<XFile> newPhotos = []; // Photos just picked, not uploaded yet

  bool aiConsent = false; // Whether the seller agreed to the AI notice

  int get photoCount => existingPhotoUrls.length + newPhotos.length; // Old and new photos together
  String get knownDefects => noDefects ? 'None' : defects.trim(); // "None", or the defects that were typed

  List<bool> get _compulsoryChecks => [ // What must be filled in, as a list of yes or no
        brand.isNotEmpty, // The phone brand is filled in
        model.trim().isNotEmpty, // The phone model is filled in
        storage.isNotEmpty, // The storage size is filled in
        ptaStatus.isNotEmpty, // The PTA approval status is filled in
        ageRange.isNotEmpty, // The age is filled in
        askingPrice != null, // The price the seller asks is set
        condition.isNotEmpty, // The condition of the phone is filled in
        noDefects || defects.trim().isNotEmpty, // Either no defects, or they are described
        description.trim().isNotEmpty, // The seller's description is filled in
        photoCount >= kMinPhotos, // There are enough photos
      ];

  List<MapEntry<bool, String>> get _optionalChecks => [ // The optional details, each with a tip
        MapEntry(ram.isNotEmpty, 'Add RAM to give buyers more to go on.'), // The tip shown while the RAM size is missing
        MapEntry(originalPrice != null, 'Add the original purchase price.'), // The tip shown while the price when new is missing
        MapEntry(batteryHealth != null, 'Add battery health to give buyers more to go on.'), // The tip shown while the battery health in percent is missing
        MapEntry(accessories.isNotEmpty, 'List what comes in the box.'), // The tip shown while the included accessories is missing
        MapEntry(warranty.trim().isNotEmpty, 'Mention any warranty that is left.'), // The tip shown while the warranty details is missing
        MapEntry(repairHistory.trim().isNotEmpty, 'Say whether the phone was ever repaired.'), // The tip shown while past repairs is missing
        MapEntry(reasonForSelling.trim().isNotEmpty, 'Tell buyers why you are selling.'), // The tip shown while why it is being sold is missing
        MapEntry(photoCount > kMinPhotos, 'Extra photos build trust. You can add up to $kMaxPhotos.'), // The tip shown while the photo count is missing
      ];

  /// 0 to 100. Compulsory fields are worth up to 50, optional ones the other 50.
  double get strength { // How complete the listing is, from 0 to 100
    final c = _compulsoryChecks.where((x) => x).length / _compulsoryChecks.length; // Share of the required fields that are filled in
    final o = _optionalChecks.where((e) => e.key).length / _optionalChecks.length; // Share of the optional fields that are filled in
    return (c * 50) + (o * 50); // Each part counts for half
  }

  /// The next optional detail worth adding, or null when everything is filled in.
  String? get nextTip { // The next tip to show the seller
    for (final e in _optionalChecks) { // Goes through the optional details
      if (!e.key) return e.value; // Returns the tip of the first missing one
    }
    return null; // Returns nothing
  }

  Listing toListing( // Turns the form values into a listing
    AppUser seller, { // The person who sells the phone
    String id = '', // Takes the unique id; default: ''
    DateTime? createdAt, // Takes when it was created
    ListingStatus status = ListingStatus.active, // Takes the current status; default: ListingStatus.active
  }) { // Starts the function body
    return Listing( // Returns the listing object
      id: id, // Passes on the unique id
      sellerId: seller.id, // Sets the seller's user id
      sellerName: seller.fullName, // Sets the seller's name
      sellerCity: seller.city, // Sets the seller's city
      brand: brand, // Passes on the phone brand
      model: model.trim(), // Sets the phone model
      storage: storage, // Passes on the storage size
      ptaStatus: ptaStatus, // Passes on the PTA approval status
      ageRange: ageRange, // Passes on how old the phone is
      askingPrice: askingPrice ?? 0, // Sets the price the seller asks
      condition: condition, // Passes on the condition of the phone
      knownDefects: knownDefects, // Passes on the defects the seller lists
      description: description.trim(), // Sets the seller's description
      photoUrls: List<String>.from(existingPhotoUrls), // Sets the photo links
      paymentPreferences: List<String>.from(paymentPreferences), // Sets the accepted payment methods
      ram: ram.isEmpty ? null : ram, // Sets the RAM size
      originalPrice: originalPrice, // Passes on the price when new
      batteryHealth: batteryHealth, // Passes on the battery health in percent
      accessories: List<String>.from(accessories), // Sets the included accessories
      warranty: warranty.trim().isEmpty ? null : warranty.trim(), // Sets the warranty details
      repairHistory: repairHistory.trim().isEmpty ? null : repairHistory.trim(), // Sets past repairs
      reasonForSelling: reasonForSelling.trim().isEmpty ? null : reasonForSelling.trim(), // Sets why it is being sold
      status: status, // Passes on the current status
      createdAt: createdAt ?? DateTime.now(), // Sets when it was created
    );
  }

  ListingDraft(); // Creates an empty form

  factory ListingDraft.fromListing(Listing l) { // Fills the form from a listing, for editing
    final d = ListingDraft() // Starts with an empty form
      ..brand = l.brand // Copies the phone brand
      ..model = l.model // Copies the phone model
      ..storage = l.storage // Copies the storage size
      ..ptaStatus = l.ptaStatus // Copies the PTA approval status
      ..ageRange = l.ageRange // Copies how old the phone is
      ..condition = l.condition // Copies the condition of the phone
      ..askingPrice = l.askingPrice // Copies the price the seller asks
      ..noDefects = l.knownDefects == 'None' // Copies the no defects
      ..defects = l.knownDefects == 'None' ? '' : l.knownDefects // Copies the defects
      ..description = l.description // Copies the seller's description
      ..paymentPreferences = List<String>.from(l.paymentPreferences) // Copies the accepted payment methods
      ..ram = l.ram ?? '' // Copies the RAM size
      ..originalPrice = l.originalPrice // Copies the price when new
      ..batteryHealth = l.batteryHealth // Copies the battery health in percent
      ..accessories = List<String>.from(l.accessories) // Copies the included accessories
      ..warranty = l.warranty ?? '' // Copies the warranty details
      ..repairHistory = l.repairHistory ?? '' // Copies past repairs
      ..reasonForSelling = l.reasonForSelling ?? '' // Copies why it is being sold
      ..existingPhotoUrls = List<String>.from(l.photoUrls) // Copies the existing photo URLs
      ..aiConsent = true; // The seller already agreed when posting
    return d; // Returns the cleaned number
  }
}

enum ListingSort { newest, priceLow, priceHigh } // The possible values of listing sort

/// What the Home screen asks the backend for. All filters combine with AND.
class ListingFilter { // Defines the type "listing filter"
  String query = ''; // The search text; starts empty
  String? brand; // Holds the phone brand (text, may be empty)
  int? minPrice; // Holds the lowest price of the range (whole number, may be empty)
  int? maxPrice; // Holds the highest price of the range (whole number, may be empty)
  String? city; // Holds the city (text, may be empty)
  String? storage; // Holds the storage size (text, may be empty)
  String? ptaStatus; // Holds the PTA approval status (text, may be empty)
  String? condition; // Holds the condition of the phone (text, may be empty)
  String? ageRange; // Holds how old the phone is (text, may be empty)
  bool hasBoxAndCharger = false; // Remembers "has box and charger"; starts as no
  ListingSort sort = ListingSort.newest; // Shows the newest phones first

  bool get hasActiveFilters => // Whether any filter is in use
      query.isNotEmpty || // The query is filled in, or
      brand != null || // The phone brand is set, or
      minPrice != null || // The lowest price of the range is set, or
      maxPrice != null || // The highest price of the range is set, or
      city != null || // The city is set, or
      storage != null || // The storage size is set, or
      ptaStatus != null || // The PTA approval status is set, or
      condition != null || // The condition of the phone is set, or
      ageRange != null || // An age is chosen, or
      hasBoxAndCharger; // Or box and charger are asked for

  void reset() { // Removes all filters
    query = ''; // Empties the query
    brand = null; // Clears the phone brand
    minPrice = null; // Clears the lowest price of the range
    maxPrice = null; // Clears the highest price of the range
    city = null; // Clears the city
    storage = null; // Clears the storage size
    ptaStatus = null; // Clears the PTA approval status
    condition = null; // Clears the condition of the phone
    ageRange = null; // Clears how old the phone is
    hasBoxAndCharger = false; // Switches off: has box and charger
    sort = ListingSort.newest; // Goes back to newest first
  }

  ListingFilter copy() => ListingFilter() // Makes a separate copy of the filter
    ..query = query // Copies the query
    ..brand = brand // Copies the phone brand
    ..minPrice = minPrice // Copies the lowest price of the range
    ..maxPrice = maxPrice // Copies the highest price of the range
    ..city = city // Copies the city
    ..storage = storage // Copies the storage size
    ..ptaStatus = ptaStatus // Copies the PTA approval status
    ..condition = condition // Copies the condition of the phone
    ..ageRange = ageRange // Copies how old the phone is
    ..hasBoxAndCharger = hasBoxAndCharger // Copies the has box and charger
    ..sort = sort; // Copies the sort
}
