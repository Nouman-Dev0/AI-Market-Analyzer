/// [toString] is the plain sentence to show, as errorMessage() expects.
class ContactException implements Exception {
  final String message;
  const ContactException(this.message);

  @override
  String toString() => message;
}

/// Sellers' phone numbers. They are not in the listings, which every user can
/// read. Both methods throw [ContactException].
abstract class ContactService {
  /// Saves the signed-in user's own number, for buyers of their phones.
  Future<void> saveMine(String phone);

  /// The number of the seller of [listingId]. Limited per day, so only ask when
  /// the buyer taps a contact button.
  Future<String> sellerPhone(String listingId);
}

/// For the local backend: Supabase refuses logins from the Firebase emulator.
class LocalContactService implements ContactService {
  @override
  Future<void> saveMine(String phone) async {}

  @override
  Future<String> sellerPhone(String listingId) async =>
      throw const ContactException('Contacting sellers does not work with the local backend.');
}
