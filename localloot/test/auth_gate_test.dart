import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/models/app_user.dart';
import 'package:localloot/providers/auth_provider.dart';
import 'package:localloot/screens/auth/auth_gate.dart';
import 'package:localloot/screens/auth/login_screen.dart';
import 'package:localloot/screens/auth/verify_email_screen.dart';
import 'package:localloot/screens/splash_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  Future<void> open(WidgetTester tester, {required bool initialized}) => tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthProvider()..initialized = initialized,
          child: const MaterialApp(home: AuthGate()),
        ),
      );

  /// Image loading needs real time, which widget tests otherwise stop.
  Future<void> loadImages(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump();
  }

  testWidgets('shows the splash screen for two seconds, then login', (tester) async {
    await open(tester, initialized: true);
    await tester.pump(const Duration(seconds: 5)); // slow loading does not use up the time
    expect(find.byType(SplashScreen), findsOneWidget);
    await loadImages(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  AppUser user({bool verified = true, String phone = '03001234567'}) => AppUser(
      id: 'u', fullName: 'A B', email: 'a@b.com', phone: phone, city: 'Lahore', emailVerified: verified);

  for (final (what, setUpAuth, expected) in <(String, void Function(AuthProvider), Finder)>[
    ('an unverified email', (auth) => auth.user = user(verified: false), find.byType(VerifyEmailScreen)),
    ('an interrupted signup', (auth) => auth.user = user(phone: ''), find.text('Finish your profile')),
    ('an account that could not load', (auth) => auth.startError = 'No internet.', find.text('Try again')),
  ]) {
    testWidgets('does not open the app or login for $what', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) {
            final auth = AuthProvider()..initialized = true;
            setUpAuth(auth);
            return auth;
          },
          child: const MaterialApp(home: AuthGate()),
        ),
      );
      await loadImages(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(expected, findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    });
  }

  testWidgets('keeps the splash screen until the saved session is checked', (tester) async {
    await open(tester, initialized: false);
    await loadImages(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(SplashScreen), findsOneWidget);
  });
}
