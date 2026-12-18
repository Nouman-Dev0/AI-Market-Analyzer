import 'dart:async'; // Imports timers, futures and timeouts
import 'dart:convert'; // Imports JSON encoding and decoding

import 'package:flutter/services.dart'; // Imports access to system services such as assets and text input rules
import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:http/http.dart' as http; // Imports the HTTP client for web requests (used as "http")
import 'package:http/testing.dart'; // Imports a fake HTTP client for tests
import 'package:localloot/core/constants.dart'; // Imports the constants
import 'package:localloot/models/listing.dart'; // Imports the listing data model
import 'package:localloot/providers/auth_provider.dart'; // Imports the auth provider
import 'package:localloot/providers/listing_provider.dart'; // Imports the listing provider
import 'package:localloot/screens/listing/product_screen.dart'; // Imports the product screen
import 'package:localloot/services/contact_service.dart'; // Imports the contact service
import 'package:localloot/services/service_registry.dart'; // Imports the service registry
import 'package:localloot/services/supabase_contact_service.dart'; // Imports the supabase contact service
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

class _FakeContacts implements ContactService { // A fake version of the contact service
  _FakeContacts(this.answer); // Needs the answer it should give
  final Future<String> Function() answer; // The answer to give
  final asked = <String>[]; // The listings that were asked for

  @override // Replaces the version from the parent class
  Future<void> saveMine(String phone) async {} // The local version saves nothing

  @override // Replaces the version from the parent class
  Future<String> sellerPhone(String listingId) { // Gets the number of a seller
    asked.add(listingId); // Remembers the listing
    return answer(); // Gives the answer
  }
}

void main() { // The tests start here
  SupabaseContactService service(MockClientHandler handler, {String? token = 'login'}) => // Makes the real service with a fake server
      SupabaseContactService(client: MockClient(handler), token: () async => token); // and a made-up login

  Matcher failsWith(String text) => // Checks the error message
      throwsA(isA<ContactException>().having((e) => e.message, 'message', contains(text))); // The message must contain this text

  test('a listing never holds a phone number', () { // Test: a listing never holds a phone number
    final listing = Listing.fromMap({'sellerPhone': '03001234567'}, 'abc'); // An old listing with a phone number in it
    expect(jsonEncode(listing.toMap()), isNot(contains('0300'))); // Checks that the result is as expected
  });

  test('asks for a number with the login and the listing id', () async { // Test: asks for a number with the login and the listing id
    final sent = <http.Request>[]; // Remembers what was sent
    final contacts = service((request) async { // A server that always says yes
      sent.add(request); // Remembers the request
      return http.Response('{"phone":"03001234567","saved":true}', 200); // Returns a made-up number
    });
    expect(await contacts.sellerPhone('abc'), '03001234567'); // Checks that the result is as expected
    await contacts.saveMine('03007654321'); // Saves the user's own number

    expect(sent.map((r) => r.method), ['POST', 'PUT']); // Checks that the result is as expected
    expect(sent.map((r) => r.body), ['{"listingId":"abc"}', '{"phone":"03007654321"}']); // Checks that the result is as expected
    expect(sent.first.url.toString(), '$kSupabaseUrl/functions/v1/seller-contact'); // Checks that the result is as expected
    expect(sent.first.headers['Authorization'], 'Bearer login'); // Checks that the result is as expected
  });

  test('every failure is a plain sentence', () async { // Test: every failure is a plain sentence
    for (final (status, body, text) in [ // Each example: number, data and message
      (429, '{"reason":"daily-limit"}', 'many sellers today'), // The server answers 429: daily limit
      (404, '{"reason":"no-contact"}', 'not added a phone number'), // The server answers 404: no contact
      (403, '{"reason":"email-not-verified"}', 'verify your email'), // The server answers 403: email not verified
      (409, '{"reason":"listing-not-active"}', 'no longer for sale'), // The server answers 409: listing not active
      (404, '{"code":"NOT_FOUND"}', 'unavailable'), // The server answers 404: not found
      (200, '<html>', 'unavailable'), // The server answers 200 with data that cannot be used
      (200, '{}', 'unavailable'), // The server answers 200 with data that cannot be used
    ]) { // End of the list
      await expectLater( // Waits, then checks the result
          service((_) async => http.Response(body, status)).sellerPhone('abc'), failsWith(text)); // Asks this server; the message must fit
    }
    await expectLater(service((_) async => throw http.ClientException('x')).sellerPhone('abc'), // A server that cannot be reached
        failsWith('internet connection')); // The message names the connection
    await expectLater( // Waits, then checks the result
        service((_) async => http.Response('', 200), token: null).saveMine('1'), failsWith('log in')); // Without a login the message says "log in"
  });

  group('contact buttons', () { // Tests about: contact buttons
    final original = ServiceRegistry.contacts; // Remembers the service from before
    tearDown(() => ServiceRegistry.contacts = original); // Puts the service from before back after each test
    final listing = Listing.fromMap({'brand': 'Redmi', 'model': '12', 'sellerId': 's'}, 'abc'); // A test listing

    Future<void> open(WidgetTester tester) async { // Opens the buttons on a screen
      tester.view.physicalSize = const Size(800, 3000); // Sets the size of the test screen
      tester.view.devicePixelRatio = 1; // One pixel is one unit on the test screen
      addTearDown(tester.view.reset); // Undoes this after the test
      await tester.pumpWidget(MultiProvider( // Draws this widget in the test
        providers: [ // The shared state objects
          ChangeNotifierProvider(create: (_) => AuthProvider()), // Creates a provider and shares it with the screens below
          ChangeNotifierProvider(create: (_) => ListingProvider()), // Creates a provider and shares it with the screens below
        ],
        child: MaterialApp(home: ProductScreen(listing: listing)), // The root of the app
      ));
    }

    testWidgets('fetch the number only when tapped, and never show it', (tester) async { // Test: fetch the number only when tapped, and never show it
      final launched = <String>[]; // The links that were opened
      tester.binding.defaultBinaryMessenger.setMockMessageHandler( // Replaces a part of the phone system
        'dev.flutter.pigeon.url_launcher_android.UrlLauncherApi.launchUrl', // Text used by this test
        (_) async => null, // It never answers
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler( // Replaces the part that opens links
        const MethodChannel('plugins.flutter.io/url_launcher'), // The name of that part
        (call) async { // Runs when a link is opened
          if (call.method == 'launch') launched.add((call.arguments as Map)['url'] as String); // Remembers the link
          return true; // Returns yes
        },
      );
      final contacts = _FakeContacts(() async => '03001234567'); // A service that gives a number
      ServiceRegistry.contacts = contacts; // Uses a fake contacts service in the test

      await open(tester); // Shows the buttons
      expect(contacts.asked, isEmpty); // Checks that contacts.asked is empty

      await tester.tap(find.text('Call')); // Taps 'Call'
      await tester.pumpAndSettle(); // Draws frames until all animations end
      await tester.tap(find.text('WhatsApp')); // Taps 'WhatsApp'
      await tester.pumpAndSettle(); // Draws frames until all animations end

      expect(contacts.asked, ['abc'], reason: 'the second tap uses the same number'); // Checks that the result is as expected
      expect(launched.first, 'tel:03001234567'); // Checks that launched.first is 'tel:03001234567'
      expect(launched.last, startsWith('https://wa.me/923001234567?text=')); // Checks that the result is as expected
      expect(find.textContaining('0300'), findsNothing); // Checks that '0300' is not shown
    });

    testWidgets('say why a number is not available', (tester) async { // Test: say why a number is not available
      ServiceRegistry.contacts = // Chooses how phone numbers are handled
          _FakeContacts(() async => throw const ContactException('Try again tomorrow.')); // A service that says the limit is reached
      await open(tester); // Shows the buttons
      await tester.tap(find.text('Call')); // Taps 'Call'
      await tester.pump(); // Draws the next frame
      await tester.pump(); // Draws the next frame
      expect(find.text('Try again tomorrow.'), findsOneWidget); // Checks that 'Try again tomorrow.' is shown
    });

    testWidgets('leaving while the number loads opens nothing', (tester) async { // Test: leaving while the number loads opens nothing
      final pending = Completer<String>(); // An answer that comes later
      ServiceRegistry.contacts = _FakeContacts(() => pending.future); // Uses a fake contacts service in the test
      await open(tester); // Shows the buttons
      await tester.tap(find.text('Call')); // Taps 'Call'
      await tester.pumpWidget(const SizedBox()); // Draws this widget in the test
      pending.complete('03001234567'); // Now the answer comes
      await tester.pump(); // Draws the next frame
      expect(tester.takeException(), isNull); // Checks that the result is as expected
    });
  });
}
