// Shared constants. Change a list here and every dropdown in the app updates.

const String kAppName = 'LocalLoot';
const String kTagline = 'Loot smart, not blind.';

/// Buy requests and orders have screens but no backend yet. While this is false
/// nothing in the app leads to them; buyers call or message the seller instead.
const bool kOrdersEnabled = false;

const int kMinPhotos = 3;
const int kMaxPhotos = 6;

/// Where listing photos are stored. firestore.rules only accepts photos from
/// here, so change both together.
const String kSupabaseUrl = 'https://ikkkwaacmyoklxzqpqhq.supabase.co';
const int kMinPasswordLength = 8;

const List<String> kBrands = [
  'Apple', 'Samsung', 'Xiaomi', 'Redmi', 'Infinix',
  'Oppo', 'Vivo', 'Tecno', 'Realme', 'Other',
];

const List<String> kCities = [
  'Islamabad', 'Rawalpindi', 'Lahore', 'Karachi', 'Peshawar', 'Quetta',
  'Faisalabad', 'Multan', 'Hyderabad', 'Sialkot', 'Gujranwala', 'Attock',
  'Abbottabad', 'Sargodha', 'Bahawalpur', 'Other',
];

const List<String> kStorageOptions = [
  '16 GB', '32 GB', '64 GB', '128 GB', '256 GB', '512 GB', '1 TB',
];
const List<String> kRamOptions = [
  '2 GB', '3 GB', '4 GB', '6 GB', '8 GB', '12 GB', '16 GB',
];
const List<String> kPtaOptions = ['PTA approved', 'Non-PTA'];
const List<String> kConditions = ['Like new', 'Good', 'Fair', 'Poor'];
const List<String> kAgeRanges = [
  'Under 6 months', '6 to 12 months', '1 to 2 years', 'Over 2 years',
];
const List<String> kAccessories = ['Box', 'Charger', 'Cable', 'Earphones', 'Case'];
const List<String> kPaymentPreferences = [
  'Cash on meeting', 'Easypaisa', 'JazzCash', 'Bank transfer',
];

/// 35000 -> "Rs. 35,000"
String formatRs(int amount) {
  final withCommas = amount
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  return 'Rs. $withCommas';
}
