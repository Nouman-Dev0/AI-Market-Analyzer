import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:localloot/core/constants.dart';
import 'package:localloot/services/listing_photo_storage.dart';
import 'package:localloot/services/supabase_photo_storage.dart';

const _public = '$kSupabaseUrl/storage/v1/object/public/listing-photos';

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('photos'));
  tearDown(() => folder.deleteSync(recursive: true));

  File photo(String name, [List<int> bytes = const [0xff, 0xd8, 0xff, 0xe0, 1]]) =>
      File('${folder.path}/$name')..writeAsBytesSync(bytes);

  SupabasePhotoStorage storage(MockClientHandler handler, {String? token = 'login'}) =>
      SupabasePhotoStorage(client: MockClient(handler), token: () async => token);

  Future<List<String>> upload(ListingPhotoStorage storage, List<File> photos) =>
      storage.upload(sellerId: 'seller', listingId: 'abc', photos: photos);

  Matcher failsWith(String text) => throwsA(
      isA<PhotoUploadException>().having((e) => e.message, 'message', contains(text)));

  test('uploads photos in order with the login', () async {
    final requests = <http.Request>[];
    final urls = await upload(storage((request) async {
      requests.add(request);
      return http.Response(jsonEncode({'url': '$_public/seller/abc/${requests.length}.jpg'}), 200);
    }), [photo('a'), photo('b')]);

    expect(urls, ['$_public/seller/abc/1.jpg', '$_public/seller/abc/2.jpg']);
    expect(requests.first.method, 'POST');
    expect(requests.first.url.toString(), '$kSupabaseUrl/functions/v1/listing-photos?listingId=abc');
    expect(requests.first.headers['Authorization'], 'Bearer login');
    expect(requests.first.bodyBytes, [0xff, 0xd8, 0xff, 0xe0, 1]);
  });

  test('removes the uploaded photos when a later one fails', () async {
    final deleted = <Object?>[];
    var posts = 0;
    final failing = storage((request) async {
      if (request.method == 'DELETE') {
        deleted.add(jsonDecode(request.body));
        return http.Response('{"deleted":1}', 200);
      }
      return ++posts == 1
          ? http.Response(jsonEncode({'url': '$_public/seller/abc/1.jpg'}), 200)
          : http.Response('{"reason":"email-not-verified"}', 403);
    });

    await expectLater(upload(failing, [photo('a'), photo('b')]), failsWith('verify your email'));
    expect(deleted, [
      {'paths': ['seller/abc/1.jpg']}
    ]);
  });

  test('every failure is a plain sentence', () async {
    final photos = [photo('a')];
    await expectLater(
        upload(storage((_) async => throw const SocketException('x')), photos), failsWith('internet connection'));
    await expectLater(
        upload(storage((_) async => http.Response('<html>', 502)), photos), failsWith('try again'));
    await expectLater(
        upload(storage((_) async => http.Response('{"url":"https://evil.example/1.jpg"}', 200)), photos),
        failsWith('try again'));
    await expectLater(
        upload(storage((_) async => http.Response('', 200), token: null), photos), failsWith('log in'));
    await expectLater(upload(storage((_) async => http.Response('', 200)), [photo('t', [1, 2])]),
        failsWith('not a JPEG or PNG'));
  });

  test('deleting never throws and skips photos stored elsewhere', () async {
    var calls = 0;
    final offline = storage((_) async {
      calls++;
      throw const SocketException('x');
    });
    await offline.delete(['https://example.com/old.jpg']);
    expect(calls, 0);
    await offline.delete(['$_public/seller/abc/1.jpg']);
    expect(calls, 1);
  });
}
