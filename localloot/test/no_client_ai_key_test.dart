import 'dart:io'; // Imports files and network errors

import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools

/// Anything built into the app can be read from the APK, so Gemini and its key
/// belong in functions/ only.
void main() { // The tests start here
  test('the app has no Gemini key and does not call Gemini itself', () { // Test: the app has no Gemini key and does not call Gemini itself
    final files = [ // The files to check
      File('pubspec.yaml'), // The settings of the app
      ...Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')), // All code files of the app
    ];
    expect(files.length, greaterThan(1)); // Checks that the result is as expected
    for (final file in files) { // Goes through the files
      final text = file.readAsStringSync(); // Reads the file
      for (final forbidden in ['GEMINI_API_KEY', 'generativelanguage.googleapis.com', 'x-goog-api-key', '.env']) { // None of these may be in the app
        expect(text.contains(forbidden), isFalse, reason: '$forbidden in ${file.path}'); // Checks that the result is as expected
      }
    }
  });
}
