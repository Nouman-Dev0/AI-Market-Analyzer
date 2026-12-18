import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:localloot/providers/auth_provider.dart'; // Imports the auth provider
import 'package:localloot/screens/auth/login_screen.dart'; // Imports the login screen
import 'package:localloot/services/auth_service.dart'; // Imports the auth service
import 'package:localloot/services/service_registry.dart'; // Imports the service registry
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

class _FakeAuth implements AuthService { // A fake version of the auth service
  _FakeAuth(this.fails); // Whether logging in should fail
  final bool fails; // Whether it should fail

  @override // Replaces the version from the parent class
  Future<void> sendPasswordResetEmail(String email) async { // Sends the password reset link
    if (fails) throw Exception('Network connection failed.'); // Fails like without internet
  }

  @override // Replaces the version from the parent class
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation); // Any method not faked here fails the test
}

void main() { // The tests start here
  final original = ServiceRegistry.auth; // Remembers the service from before
  tearDown(() => ServiceRegistry.auth = original); // Puts the service from before back after each test

  for (final fails in [false, true]) { // Tries success and failure
    testWidgets('forgot password ${fails ? 'reports a failure' : 'confirms the email'}', (tester) async { // Test: forgot password ...
      ServiceRegistry.auth = _FakeAuth(fails); // Uses a fake auth service in the test
      await tester.pumpWidget(ChangeNotifierProvider( // Draws this widget in the test
        create: (_) => AuthProvider(), // Creates the object
        child: const MaterialApp(home: LoginScreen()), // The root of the app
      ));
      await tester.pump(); // Draws the next frame
      await tester.enterText(find.byType(TextFormField).first, 'a@b.com'); // Types text into a field
      await tester.tap(find.text('Forgot Password?')); // Taps 'Forgot Password?'
      await tester.pump(); // Draws the next frame
      await tester.pump(); // Draws the next frame

      expect(find.textContaining('Password reset email sent'), fails ? findsNothing : findsOneWidget); // Checks that the result is as expected
      expect(find.text('Network connection failed.'), fails ? findsOneWidget : findsNothing); // Checks that the result is as expected
    });
  }
}
