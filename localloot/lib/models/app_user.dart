/// The signed-in person. One account type: everyone can buy and sell.
class AppUser { // Defines the type "app user"
  final String id; // Holds the unique id (text)
  final String fullName; // Holds the person's full name (text)
  final String email; // Holds the email address (text)
  final String phone; // normalised, e.g. 03001234567
  final String city; // Holds the city (text)
  final bool emailVerified; // Whether the email is verified

  const AppUser({ // Constructor; its values are listed below
    required this.id, // The unique id (required)
    required this.fullName, // The person's full name (required)
    required this.email, // The email address (required)
    required this.phone, // The phone number (required)
    required this.city, // The city (required)
    required this.emailVerified, // Whether the email is verified (required)
  });

  /// False when signup was interrupted before the details were saved.
  bool get hasProfile => // Whether the profile is complete
      fullName.trim().isNotEmpty && phone.trim().isNotEmpty && city.trim().isNotEmpty; // Name, phone and city must all be filled in

  String get firstName => fullName.trim().split(' ').first; // The first word of the full name

  AppUser copyWith({String? fullName, String? phone, String? city, bool? emailVerified}) { // Makes a copy with some values changed
    return AppUser( // Returns the new user object
      id: id, // Passes on the unique id
      fullName: fullName ?? this.fullName, // Sets the person's full name
      email: email, // Passes on the email address
      phone: phone ?? this.phone, // Sets the phone number
      city: city ?? this.city, // Sets the city
      emailVerified: emailVerified ?? this.emailVerified, // Sets whether the email is verified
    );
  }

  Map<String, dynamic> toMap() => { // Turns the user into data for the database
        'fullName': fullName, // Passes on the person's full name
        'email': email, // Passes on the email address
        'phone': phone, // Passes on the phone number
        'city': city, // Passes on the city
        'emailVerified': emailVerified, // Passes on whether the email is verified
      };

  factory AppUser.fromMap(Map<String, dynamic> m, String id) => AppUser( // Builds the user from database data
        id: id, // Passes on the unique id
        fullName: (m['fullName'] ?? '') as String, // Sets the person's full name
        email: (m['email'] ?? '') as String, // Sets the email address
        phone: (m['phone'] ?? '') as String, // Sets the phone number
        city: (m['city'] ?? '') as String, // Sets the city
        emailVerified: m['emailVerified'] == true, // Sets whether the email is verified
      );
}
