import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/providers/auth_provider.dart'; // Imports the auth provider
import 'package:localloot/providers/listing_provider.dart'; // Imports the listing provider
import 'package:localloot/providers/order_provider.dart'; // Imports the order provider
import 'package:localloot/screens/main_shell.dart'; // Imports the main shell
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

void main() { // The tests start here
  for (final scale in [1.0, 1.3, 2.0, 3.0]) { // With normal and large text
    testWidgets('bottom navigation fits at text scale $scale', (tester) async { // Test: bottom navigation fits at text scale ...
      tester.view.physicalSize = const Size(360, 740); // Sets the size of the test screen
      tester.view.devicePixelRatio = 1; // One pixel is one unit on the test screen
      tester.platformDispatcher.textScaleFactorTestValue = scale; // Sets the size of the text
      addTearDown(tester.view.reset); // Undoes this after the test
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue); // Undoes this after the test

      // Only the bar is under test here, not the screens behind it.
      final barErrors = <String>[]; // Problems found in the bar
      final originalOnError = FlutterError.onError; // Remembers the normal error handling
      FlutterError.onError = (details) { // Catches errors of the screen
        final text = details.toString(); // The text of the error
        if (text.contains('main_shell.dart')) barErrors.add(text); // Keeps it when it is about the bar
      };

      await tester.pumpWidget( // Draws this widget in the test
        MultiProvider( // Shares several providers at once
          providers: [ // The shared state objects
            ChangeNotifierProvider(create: (_) => AuthProvider()), // Creates a provider and shares it with the screens below
            ChangeNotifierProvider(create: (_) => ListingProvider()), // Creates a provider and shares it with the screens below
            ChangeNotifierProvider(create: (_) => OrderProvider()), // Creates a provider and shares it with the screens below
          ],
          child: const MaterialApp(home: MainShell()), // The root of the app
        ),
      );
      await tester.pump(); // Draws the next frame
      FlutterError.onError = originalOnError; // Puts the normal error handling back

      expect(barErrors, isEmpty); // Checks that barErrors is empty
      final bar = tester.getRect(find.byType(BottomAppBar)); // The area of the bar
      for (final label in ['Home', 'Saved', 'My Listings', 'Profile']) { // Each button of the bar
        final text = find.descendant(of: find.byType(BottomAppBar), matching: find.text(label)); // Finds its text in the bar
        final rect = tester.getRect(text); // The area of the text
        expect(rect.top >= bar.top && rect.bottom <= bar.bottom, isTrue, reason: '$label: $rect in $bar'); // Checks that the result is as expected
      }
    });
  }
}
