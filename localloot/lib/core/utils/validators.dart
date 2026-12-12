import '../constants.dart';

/// All form validators in one place. Each returns an error message or null.
class Validators {
  static String? required(String? v, [String label = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  static String? name(String? v) {
    final e = required(v, 'Full name');
    if (e != null) return e;
    return v!.trim().length < 3 ? 'Enter your full name' : null;
  }

  static final RegExp _emailRe =
      RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$');

  static String? email(String? v) {
    final e = required(v, 'Email');
    if (e != null) return e;
    return _emailRe.hasMatch(v!.trim()) ? null : 'Enter a valid email address';
  }

  /// +923001234567, 923001234567 and 0300-1234567 all become 03001234567.
  static String normalizePhone(String raw) {
    var d = raw.replaceAll(RegExp(r'[\s\-()]'), '');
    if (d.startsWith('+92')) {
      d = '0${d.substring(3)}';
    } else if (d.startsWith('92') && d.length == 12) {
      d = '0${d.substring(2)}';
    }
    return d;
  }

  static String? phone(String? v) {
    final e = required(v, 'Phone number');
    if (e != null) return e;
    return RegExp(r'^03[0-4]\d{8}$').hasMatch(normalizePhone(v!))
        ? null
        : 'Enter a valid number like 0300-1234567';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    return v.length < kMinPasswordLength
        ? 'Password must be at least $kMinPasswordLength characters'
        : null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (v) {
      if (v == null || v.isEmpty) return 'Confirm your password';
      return v == original() ? null : 'Passwords do not match';
    };
  }

  static String? price(String? v, [String label = 'Price']) {
    final e = required(v, label);
    if (e != null) return e;
    final n = int.tryParse(v!.trim());
    if (n == null || n <= 0) return 'Enter a valid amount';
    return n > 10000000 ? 'That amount looks too high' : null;
  }

  /// Optional price: empty is fine, otherwise it must be a valid amount.
  static String? priceOptional(String? v) =>
      (v == null || v.trim().isEmpty) ? null : price(v);

  static String? batteryOptional(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = int.tryParse(v.trim());
    return (n == null || n < 1 || n > 100) ? 'Enter a number from 1 to 100' : null;
  }
}
