/// [toString] is the plain sentence to show, as errorMessage() expects.
class ContactException implements Exception { // An error type: contact exception
  final String message; // Holds the message (text)
  const ContactException(this.message); // Constructor with the values it needs

  @override // Replaces the version from the parent class
  String toString() => message; // Shows only the message when printed
}

/// Sellers' phone numbers. They are not in the listings, which every user can
/// read. Both methods throw [ContactException].
abstract class ContactService { // Lists what every contact service must be able to do
  /// Saves the signed-in user's own number, for buyers of their phones.
  Future<void> saveMine(String phone); // Saves the user's own number

  /// The number of the seller of [listingId]. Limited per day, so only ask when
  /// the buyer taps a contact button.
  Future<String> sellerPhone(String listingId); // Gets the number of a seller
}

/// For the local backend: Supabase refuses logins from the Firebase emulator.
class LocalContactService implements ContactService { // One version of the contact service
  @override // Replaces the version from the parent class
  Future<void> saveMine(String phone) async {} // The local version saves nothing

  @override // Replaces the version from the parent class
  Future<String> sellerPhone(String listingId) async => // The local version gives a fixed answer
      throw const ContactException('Contacting sellers does not work with the local backend.'); // Stops with this error
}
