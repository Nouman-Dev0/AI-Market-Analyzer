import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/core/constants.dart'; // Imports the constants
import 'package:localloot/models/app_user.dart'; // Imports the app user data model
import 'package:localloot/models/listing.dart'; // Imports the listing data model
import 'package:localloot/providers/auth_provider.dart'; // Imports the auth provider
import 'package:localloot/providers/listing_provider.dart'; // Imports the listing provider
import 'package:localloot/screens/home/home_screen.dart'; // Imports the home screen
import 'package:localloot/screens/home/widgets/home_header.dart'; // Imports the home header
import 'package:localloot/services/listing_service.dart'; // Imports the listing service
import 'package:localloot/services/service_registry.dart'; // Imports the service registry
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

/// An empty feed, so only the header is under test.
class FakeListings implements ListingService { // A fake version of the listing service
  @override // Replaces the version from the parent class
  Future<List<Listing>> getListings(ListingFilter filter) async => []; // There are no phones

  @override // Replaces the version from the parent class
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation); // Any method not faked here fails the test
}

void main() { // The tests start here
  final original = ServiceRegistry.listings; // Remembers the service from before
  setUp(() => ServiceRegistry.listings = FakeListings()); // Runs before every test
  tearDown(() => ServiceRegistry.listings = original); // Puts the service from before back after each test

  for (final city in ['', 'Rawalpindi']) { // Without and with a city
    for (final scale in [1.0, 1.3, 2.0, 3.0]) { // With normal and large text
      testWidgets('home header fits at text scale $scale, city "$city"', (tester) async { // Test: home header fits at text scale ...
        tester.view.physicalSize = const Size(360, 740); // Sets the size of the test screen
        tester.view.devicePixelRatio = 1; // One pixel is one unit on the test screen
        tester.platformDispatcher.textScaleFactorTestValue = scale; // Sets the size of the text
        addTearDown(tester.view.reset); // Undoes this after the test
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue); // Undoes this after the test

        final auth = AuthProvider() // A test account
          ..user = AppUser( // Logs in a test user
            id: 'u1', // The unique id: 'u1'
            fullName: 'Test User', // The person's full name: 'Test User'
            email: 'test@example.com', // The email address: 'test@example.com'
            phone: '03001234567', // The phone number: '03001234567'
            city: city, // Passes on the city
            emailVerified: true, // Whether the email is verified: yes
          );

        await tester.pumpWidget( // Draws this widget in the test
          MultiProvider( // Shares several providers at once
            providers: [ // The shared state objects
              ChangeNotifierProvider.value(value: auth), // Creates a provider and shares it with the screens below
              ChangeNotifierProvider(create: (_) => ListingProvider()), // Creates a provider and shares it with the screens below
            ],
            child: const MaterialApp(home: HomeScreen()), // The root of the app
          ),
        );
        await tester.pump(); // Draws the next frame

        // Any RenderFlex overflow fails the test by itself. Also check that
        // the tagline and city stay inside the header.
        final header = tester.getRect(find.byType(HomeHeader)); // The area of the header
        for (final label in [kTagline, if (city.isNotEmpty) city]) { // The slogan, and the city if there is one
          final text = find.descendant(of: find.byType(HomeHeader), matching: find.text(label)); // Finds the text in the header
          final rect = tester.getRect(text); // The area of the text
          expect(rect.left >= header.left && rect.right <= header.right + 0.01, isTrue, reason: '$label: $rect in $header'); // Checks that the result is as expected
        }
      });
    }
  }
}
