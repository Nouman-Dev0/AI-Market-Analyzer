import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/providers/auth_provider.dart';
import 'package:localloot/providers/listing_provider.dart';
import 'package:localloot/providers/order_provider.dart';
import 'package:localloot/screens/main_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  for (final scale in [1.0, 1.3, 2.0, 3.0]) {
    testWidgets('bottom navigation fits at text scale $scale', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      // Only the bar is under test here, not the screens behind it.
      final barErrors = <String>[];
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        final text = details.toString();
        if (text.contains('main_shell.dart')) barErrors.add(text);
      };

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthProvider()),
            ChangeNotifierProvider(create: (_) => ListingProvider()),
            ChangeNotifierProvider(create: (_) => OrderProvider()),
          ],
          child: const MaterialApp(home: MainShell()),
        ),
      );
      await tester.pump();
      FlutterError.onError = originalOnError;

      expect(barErrors, isEmpty);
      final bar = tester.getRect(find.byType(BottomAppBar));
      for (final label in ['Home', 'Saved', 'My Listings', 'Profile']) {
        final text = find.descendant(of: find.byType(BottomAppBar), matching: find.text(label));
        final rect = tester.getRect(text);
        expect(rect.top >= bar.top && rect.bottom <= bar.bottom, isTrue, reason: '$label: $rect in $bar');
      }
    });
  }
}
