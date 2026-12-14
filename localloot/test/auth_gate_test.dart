import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/providers/auth_provider.dart';
import 'package:localloot/screens/auth/auth_gate.dart';
import 'package:localloot/screens/auth/login_screen.dart';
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

  testWidgets('keeps the splash screen until the saved session is checked', (tester) async {
    await open(tester, initialized: false);
    await loadImages(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(SplashScreen), findsOneWidget);
  });
}
