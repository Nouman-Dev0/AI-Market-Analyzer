/// The signed-in person. One account type: everyone can buy and sell.
class AppUser {
  final String id;
  final String fullName;
  final String email;
  final String phone; // normalised, e.g. 03001234567
  final String city;
  final bool emailVerified;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.city,
    required this.emailVerified,
  });

  /// False when signup was interrupted before the details were saved.
  bool get hasProfile =>
      fullName.trim().isNotEmpty && phone.trim().isNotEmpty && city.trim().isNotEmpty;

  String get firstName => fullName.trim().split(' ').first;

  AppUser copyWith({String? fullName, String? phone, String? city, bool? emailVerified}) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      emailVerified: emailVerified ?? this.emailVerified,
    );
  }

  Map<String, dynamic> toMap() => {
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'city': city,
        'emailVerified': emailVerified,
      };

  factory AppUser.fromMap(Map<String, dynamic> m, String id) => AppUser(
        id: id,
        fullName: (m['fullName'] ?? '') as String,
        email: (m['email'] ?? '') as String,
        phone: (m['phone'] ?? '') as String,
        city: (m['city'] ?? '') as String,
        emailVerified: m['emailVerified'] == true,
      );
}
