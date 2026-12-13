import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Anything built into the app can be read from the APK, so Gemini and its key
/// belong in functions/ only.
void main() {
  test('the app has no Gemini key and does not call Gemini itself', () {
    final files = [
      File('pubspec.yaml'),
      ...Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')),
    ];
    expect(files.length, greaterThan(1));
    for (final file in files) {
      final text = file.readAsStringSync();
      for (final forbidden in ['GEMINI_API_KEY', 'generativelanguage.googleapis.com', 'x-goog-api-key', '.env']) {
        expect(text.contains(forbidden), isFalse, reason: '$forbidden in ${file.path}');
      }
    }
  });
}
