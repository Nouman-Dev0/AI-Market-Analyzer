import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:localloot/core/constants.dart';
import 'package:localloot/models/listing.dart';
import 'package:localloot/providers/auth_provider.dart';
import 'package:localloot/providers/listing_provider.dart';
import 'package:localloot/screens/listing/product_screen.dart';
import 'package:localloot/services/contact_service.dart';
import 'package:localloot/services/service_registry.dart';
import 'package:localloot/services/supabase_contact_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakeContacts implements ContactService {
  _FakeContacts(this.answer);
  final Future<String> Function() answer;
  final asked = <String>[];

  @override
  Future<void> saveMine(String phone) async {}

  @override
  Future<String> sellerPhone(String listingId) {
    asked.add(listingId);
    return answer();
  }
}

void main() {
  SupabaseContactService service(MockClientHandler handler, {String? token = 'login'}) =>
      SupabaseContactService(client: MockClient(handler), token: () async => token);

  Matcher failsWith(String text) =>
      throwsA(isA<ContactException>().having((e) => e.message, 'message', contains(text)));

  test('a listing never holds a phone number', () {
    final listing = Listing.fromMap({'sellerPhone': '03001234567'}, 'abc');
    expect(jsonEncode(listing.toMap()), isNot(contains('0300')));
  });

  test('asks for a number with the login and the listing id', () async {
    final sent = <http.Request>[];
    final contacts = service((request) async {
      sent.add(request);
      return http.Response('{"phone":"03001234567","saved":true}', 200);
    });
    expect(await contacts.sellerPhone('abc'), '03001234567');
    await contacts.saveMine('03007654321');

    expect(sent.map((r) => r.method), ['POST', 'PUT']);
    expect(sent.map((r) => r.body), ['{"listingId":"abc"}', '{"phone":"03007654321"}']);
    expect(sent.first.url.toString(), '$kSupabaseUrl/functions/v1/seller-contact');
    expect(sent.first.headers['Authorization'], 'Bearer login');
  });

  test('every failure is a plain sentence', () async {
    for (final (status, body, text) in [
      (429, '{"reason":"daily-limit"}', 'many sellers today'),
      (404, '{"reason":"no-contact"}', 'not added a phone number'),
      (403, '{"reason":"email-not-verified"}', 'verify your email'),
      (409, '{"reason":"listing-not-active"}', 'no longer for sale'),
      (404, '{"code":"NOT_FOUND"}', 'unavailable'),
      (200, '<html>', 'unavailable'),
      (200, '{}', 'unavailable'),
    ]) {
      await expectLater(
          service((_) async => http.Response(body, status)).sellerPhone('abc'), failsWith(text));
    }
    await expectLater(service((_) async => throw http.ClientException('x')).sellerPhone('abc'),
        failsWith('internet connection'));
    await expectLater(
        service((_) async => http.Response('', 200), token: null).saveMine('1'), failsWith('log in'));
  });

  group('contact buttons', () {
    final original = ServiceRegistry.contacts;
    tearDown(() => ServiceRegistry.contacts = original);
    final listing = Listing.fromMap({'brand': 'Redmi', 'model': '12', 'sellerId': 's'}, 'abc');

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => ListingProvider()),
        ],
        child: MaterialApp(home: ProductScreen(listing: listing)),
      ));
    }

    testWidgets('fetch the number only when tapped, and never show it', (tester) async {
      final launched = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'dev.flutter.pigeon.url_launcher_android.UrlLauncherApi.launchUrl',
        (_) async => null,
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        (call) async {
          if (call.method == 'launch') launched.add((call.arguments as Map)['url'] as String);
          return true;
        },
      );
      final contacts = _FakeContacts(() async => '03001234567');
      ServiceRegistry.contacts = contacts;

      await open(tester);
      expect(contacts.asked, isEmpty);

      await tester.tap(find.text('Call'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('WhatsApp'));
      await tester.pumpAndSettle();

      expect(contacts.asked, ['abc'], reason: 'the second tap uses the same number');
      expect(launched.first, 'tel:03001234567');
      expect(launched.last, startsWith('https://wa.me/923001234567?text='));
      expect(find.textContaining('0300'), findsNothing);
    });

    testWidgets('say why a number is not available', (tester) async {
      ServiceRegistry.contacts =
          _FakeContacts(() async => throw const ContactException('Try again tomorrow.'));
      await open(tester);
      await tester.tap(find.text('Call'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Try again tomorrow.'), findsOneWidget);
    });

    testWidgets('leaving while the number loads opens nothing', (tester) async {
      final pending = Completer<String>();
      ServiceRegistry.contacts = _FakeContacts(() => pending.future);
      await open(tester);
      await tester.tap(find.text('Call'));
      await tester.pumpWidget(const SizedBox());
      pending.complete('03001234567');
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
