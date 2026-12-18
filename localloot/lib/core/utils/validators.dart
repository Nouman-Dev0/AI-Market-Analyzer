import '../constants.dart'; // Imports the constants

/// All form validators in one place. Each returns an error message or null.
class Validators { // Defines the type "validators"
  static String? required(String? v, [String label = 'This field']) => // Checks that a field is not empty
      (v == null || v.trim().isEmpty) ? '$label is required' : null; // Returns an error when it is empty

  static String? name(String? v) { // Checks the full name
    final e = required(v, 'Full name'); // First checks that the name is not empty
    if (e != null) return e; // Returns that error if there is one
    return v!.trim().length < 3 ? 'Enter your full name' : null; // A name needs at least 3 letters
  }

  static final RegExp _emailRe = // The pattern of a valid email address
      RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$'); // Name, then @, then a domain such as gmail.com

  static String? email(String? v) { // Checks the email address
    final e = required(v, 'Email'); // First checks that the email is not empty
    if (e != null) return e; // Returns that error if there is one
    return _emailRe.hasMatch(v!.trim()) ? null : 'Enter a valid email address'; // Returns an error when the pattern does not match
  }

  /// +923001234567, 923001234567 and 0300-1234567 all become 03001234567.
  static String normalizePhone(String raw) { // Writes phone numbers in one format, 03xxxxxxxxx
    var d = raw.replaceAll(RegExp(r'[\s\-()]'), ''); // Removes spaces, dashes and brackets
    if (d.startsWith('+92')) { // A number that starts with +92
      d = '0${d.substring(3)}'; // Replaces +92 with 0
    } else if (d.startsWith('92') && d.length == 12) { // A number that starts with 92
      d = '0${d.substring(2)}'; // Replaces 92 with 0
    }
    return d; // Returns the cleaned number
  }

  static String? phone(String? v) { // Checks the phone number
    final e = required(v, 'Phone number'); // First checks that the phone is not empty
    if (e != null) return e; // Returns that error if there is one
    return RegExp(r'^03[0-4]\d{8}$').hasMatch(normalizePhone(v!)) // It must be a Pakistani mobile number with 11 digits
        ? null // If so: nothing
        : 'Enter a valid number like 0300-1234567'; // Otherwise shows this error
  }

  static String? password(String? v) { // Checks the password
    if (v == null || v.isEmpty) return 'Password is required'; // Error when no password was typed
    return v.length < kMinPasswordLength // Compares the length with the minimum
        ? 'Password must be at least $kMinPasswordLength characters' // Error when it is too short
        : null; // If not: nothing
  }

  static String? Function(String?) confirmPassword(String Function() original) { // Checks that both passwords are the same
    return (v) { // Returns the function that does the check
      if (v == null || v.isEmpty) return 'Confirm your password'; // Error when the second password is empty
      return v == original() ? null : 'Passwords do not match'; // Error when the two are different
    };
  }

  static String? price(String? v, [String label = 'Price']) { // Checks a price
    final e = required(v, label); // First checks that the price is not empty
    if (e != null) return e; // Returns that error if there is one
    final n = int.tryParse(v!.trim()); // Turns the text into a whole number
    if (n == null || n <= 0) return 'Enter a valid amount'; // Error when it is not a positive number
    return n > 10000000 ? 'That amount looks too high' : null; // Error when it is above ten million
  }

  /// Optional price: empty is fine, otherwise it must be a valid amount.
  static String? priceOptional(String? v) => // Checks a price that may be left empty
      (v == null || v.trim().isEmpty) ? null : price(v); // Empty is fine; otherwise check it as a price

  static String? batteryOptional(String? v) { // Checks a battery percentage that may be left empty
    if (v == null || v.trim().isEmpty) return null; // Empty is fine
    final n = int.tryParse(v.trim()); // Turns the text into a whole number
    return (n == null || n < 1 || n > 100) ? 'Enter a number from 1 to 100' : null; // Error when it is not between 1 and 100
  }
}
