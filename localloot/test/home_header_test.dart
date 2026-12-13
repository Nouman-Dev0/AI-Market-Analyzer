import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/core/constants.dart';
import 'package:localloot/models/app_user.dart';
import 'package:localloot/models/listing.dart';
import 'package:localloot/providers/auth_provider.dart';
import 'package:localloot/providers/listing_provider.dart';
import 'package:localloot/screens/home/home_screen.dart';
import 'package:localloot/screens/home/widgets/home_header.dart';
import 'package:localloot/services/listing_service.dart';
import 'package:localloot/services/service_registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// An empty feed, so only the header is under test.
class FakeListings implements ListingService {
  @override
  Future<List<Listing>> getListings(ListingFilter filter) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final original = ServiceRegistry.listings;
  setUp(() => ServiceRegistry.listings = FakeListings());
  tearDown(() => ServiceRegistry.listings = original);

  for (final city in ['', 'Rawalpindi']) {
    for (final scale in [1.0, 1.3, 2.0, 3.0]) {
      testWidgets('home header fits at text scale $scale, city "$city"', (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final auth = AuthProvider()
          ..user = AppUser(
            id: 'u1',
            fullName: 'Test User',
            email: 'test@example.com',
            phone: '03001234567',
            city: city,
            emailVerified: true,
          );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: auth),
              ChangeNotifierProvider(create: (_) => ListingProvider()),
            ],
            child: const MaterialApp(home: HomeScreen()),
          ),
        );
        await tester.pump();

        // Any RenderFlex overflow fails the test by itself. Also check that
        // the tagline and city stay inside the header.
        final header = tester.getRect(find.byType(HomeHeader));
        for (final label in [kTagline, if (city.isNotEmpty) city]) {
          final text = find.descendant(of: find.byType(HomeHeader), matching: find.text(label));
          final rect = tester.getRect(text);
          expect(rect.left >= header.left && rect.right <= header.right + 0.01, isTrue, reason: '$label: $rect in $header');
        }
      });
    }
  }
}
