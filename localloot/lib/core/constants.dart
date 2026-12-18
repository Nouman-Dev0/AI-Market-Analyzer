// Shared constants. Change a list here and every dropdown in the app updates.

const String kAppName = 'LocalLoot'; // The app's name, used everywhere
const String kTagline = 'Loot smart, not blind.'; // The slogan of the app

/// Buy requests and orders have screens but no backend yet. While this is false
/// nothing in the app leads to them; buyers call or message the seller instead.
const bool kOrdersEnabled = false; // Keeps the unfinished orders feature hidden

const int kMinPhotos = 3; // Fewest photos a listing needs
const int kMaxPhotos = 6; // Most photos a listing may have

/// Where listing photos are stored. firestore.rules only accepts photos from
/// here, so change both together.
const String kSupabaseUrl = 'https://ikkkwaacmyoklxzqpqhq.supabase.co'; // Address of the Supabase project
const int kMinPasswordLength = 8; // Shortest password allowed

const List<String> kBrands = [ // The brands a seller can choose
  'Apple', 'Samsung', 'Xiaomi', 'Redmi', 'Infinix', // Brand choices
  'Oppo', 'Vivo', 'Tecno', 'Realme', 'Other', // More brand choices
];

const List<String> kCities = [ // The cities a user can choose
  'Islamabad', 'Rawalpindi', 'Lahore', 'Karachi', 'Peshawar', 'Quetta', // City choices
  'Faisalabad', 'Multan', 'Hyderabad', 'Sialkot', 'Gujranwala', 'Attock', // More city choices
  'Abbottabad', 'Sargodha', 'Bahawalpur', 'Other', // The last city choices
];

const List<String> kStorageOptions = [ // The storage sizes to choose from
  '16 GB', '32 GB', '64 GB', '128 GB', '256 GB', '512 GB', '1 TB', // Storage choices
];
const List<String> kRamOptions = [ // The RAM sizes to choose from
  '2 GB', '3 GB', '4 GB', '6 GB', '8 GB', '12 GB', '16 GB', // RAM choices
];
const List<String> kPtaOptions = ['PTA approved', 'Non-PTA']; // PTA choices: approved in Pakistan or not
const List<String> kConditions = ['Like new', 'Good', 'Fair', 'Poor']; // Condition choices, from best to worst
const List<String> kAgeRanges = [ // The age choices
  'Under 6 months', '6 to 12 months', '1 to 2 years', 'Over 2 years', // Age choices
];
const List<String> kAccessories = ['Box', 'Charger', 'Cable', 'Earphones', 'Case']; // Items that can come with the phone
const List<String> kPaymentPreferences = [ // The payment methods to choose from
  'Cash on meeting', 'Easypaisa', 'JazzCash', 'Bank transfer', // Payment choices
];

/// 35000 -> "Rs. 35,000"
String formatRs(int amount) { // Turns a number into a price text
  final withCommas = amount // Starts with the amount
      .toString() // Turns it into text
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ','); // Puts a comma after every three digits
  return 'Rs. $withCommas'; // Adds "Rs." in front
}
