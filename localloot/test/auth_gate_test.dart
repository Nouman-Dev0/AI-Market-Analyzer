import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/models/app_user.dart'; // Imports the app user data model
import 'package:localloot/providers/auth_provider.dart'; // Imports the auth provider
import 'package:localloot/screens/auth/auth_gate.dart'; // Imports the auth gate
import 'package:localloot/screens/auth/login_screen.dart'; // Imports the login screen
import 'package:localloot/screens/auth/verify_email_screen.dart'; // Imports the verify email screen
import 'package:localloot/screens/splash_screen.dart'; // Imports the splash screen
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

void main() { // The tests start here
  Future<void> open(WidgetTester tester, {required bool initialized}) => tester.pumpWidget( // Opens the start of the app
        ChangeNotifierProvider( // Creates a provider and shares it with the screens below
          create: (_) => AuthProvider()..initialized = initialized, // Creates the object
          child: const MaterialApp(home: AuthGate()), // The root of the app
        ),
      );

  /// Image loading needs real time, which widget tests otherwise stop.
  Future<void> loadImages(WidgetTester tester) async { // Waits until the pictures are there
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500))); // Waits half a second
    await tester.pump(); // Draws the next frame
  }

  testWidgets('shows the splash screen for two seconds, then login', (tester) async { // Test: shows the splash screen for two seconds, then login
    await open(tester, initialized: true); // Opens the app after loading
    await tester.pump(const Duration(seconds: 5)); // slow loading does not use up the time
    expect(find.byType(SplashScreen), findsOneWidget); // Checks that the splash screen is shown
    await loadImages(tester); // Waits for the logo
    await tester.pump(const Duration(seconds: 1)); // Moves time forward and redraws
    expect(find.byType(SplashScreen), findsOneWidget); // Checks that the splash screen is shown
    await tester.pump(const Duration(seconds: 2)); // Moves time forward and redraws
    expect(find.byType(LoginScreen), findsOneWidget); // Checks that the login screen is shown
  });

  AppUser user({bool verified = true, String phone = '03001234567'}) => AppUser( // Makes a test user
      id: 'u', fullName: 'A B', email: 'a@b.com', phone: phone, city: 'Lahore', emailVerified: verified); // With made-up details

  for (final (what, setUpAuth, expected) in <(String, void Function(AuthProvider), Finder)>[ // Each example: name, state and expected screen
    ('an unverified email', (auth) => auth.user = user(verified: false), find.byType(VerifyEmailScreen)), // Example to test: an unverified email
    ('an interrupted signup', (auth) => auth.user = user(phone: ''), find.text('Finish your profile')), // Example to test: an interrupted signup
    ('an account that could not load', (auth) => auth.startError = 'No internet.', find.text('Try again')), // Example to test: an account that could not load
  ]) { // End of the list
    testWidgets('does not open the app or login for $what', (tester) async { // Test: does not open the app or login for ...
      await tester.pumpWidget( // Draws this widget in the test
        ChangeNotifierProvider( // Creates a provider and shares it with the screens below
          create: (_) { // Creates the object
            final auth = AuthProvider()..initialized = true; // An account that has finished loading
            setUpAuth(auth); // Sets the state of this example
            return auth; // Returns the account
          },
          child: const MaterialApp(home: AuthGate()), // The root of the app
        ),
      );
      await loadImages(tester); // Waits for the logo
      await tester.pump(const Duration(seconds: 3)); // Moves time forward and redraws
      await tester.pump(); // Draws the next frame
      expect(expected, findsOneWidget); // Checks that the result is as expected
      expect(find.byType(LoginScreen), findsNothing); // Checks that the login screen is not shown
    });
  }

  testWidgets('keeps the splash screen until the saved session is checked', (tester) async { // Test: keeps the splash screen until the saved session is checked
    await open(tester, initialized: false); // Opens the app while it is loading
    await loadImages(tester); // Waits for the logo
    await tester.pump(const Duration(seconds: 5)); // Moves time forward and redraws
    expect(find.byType(SplashScreen), findsOneWidget); // Checks that the splash screen is shown
  });
}
