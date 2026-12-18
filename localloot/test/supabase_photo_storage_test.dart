import 'dart:convert'; // Imports JSON encoding and decoding
import 'dart:io'; // Imports files and network errors

import 'package:flutter_test/flutter_test.dart'; // Imports Flutter's testing tools
import 'package:http/http.dart' as http; // Imports the HTTP client for web requests (used as "http")
import 'package:http/testing.dart'; // Imports a fake HTTP client for tests
import 'package:localloot/core/constants.dart'; // Imports the constants
import 'package:localloot/services/listing_photo_storage.dart'; // Imports the listing photo storage
import 'package:localloot/services/supabase_photo_storage.dart'; // Imports the supabase photo storage

const _public = '$kSupabaseUrl/storage/v1/object/public/listing-photos'; // The start of every photo link

void main() { // The tests start here
  late Directory folder; // Holds the folder
  setUp(() => folder = Directory.systemTemp.createTempSync('photos')); // Runs before every test
  tearDown(() => folder.deleteSync(recursive: true)); // Runs after every test

  File photo(String name, [List<int> bytes = const [0xff, 0xd8, 0xff, 0xe0, 1]]) => // Makes a photo file for the test
      File('${folder.path}/$name')..writeAsBytesSync(bytes); // Writes these bytes into it

  SupabasePhotoStorage storage(MockClientHandler handler, {String? token = 'login'}) => // Makes the real storage with a fake server
      SupabasePhotoStorage(client: MockClient(handler), token: () async => token); // and a made-up login

  Future<List<String>> upload(ListingPhotoStorage storage, List<File> photos) => // Uploads photos
      storage.upload(sellerId: 'seller', listingId: 'abc', photos: photos); // for a made-up listing

  Matcher failsWith(String text) => throwsA( // Checks the error message
      isA<PhotoUploadException>().having((e) => e.message, 'message', contains(text))); // The message must contain this text

  test('uploads photos in order with the login', () async { // Test: uploads photos in order with the login
    final requests = <http.Request>[]; // Remembers what was sent
    final urls = await upload(storage((request) async { // Uploads two photos
      requests.add(request); // Remembers the request
      return http.Response(jsonEncode({'url': '$_public/seller/abc/${requests.length}.jpg'}), 200); // Returns a link with a number
    }), [photo('a'), photo('b')]); // The two photos

    expect(urls, ['$_public/seller/abc/1.jpg', '$_public/seller/abc/2.jpg']); // Checks that the result is as expected
    expect(requests.first.method, 'POST'); // Checks that requests.first.method is 'POST'
    expect(requests.first.url.toString(), '$kSupabaseUrl/functions/v1/listing-photos?listingId=abc'); // Checks that the result is as expected
    expect(requests.first.headers['Authorization'], 'Bearer login'); // Checks that the result is as expected
    expect(requests.first.bodyBytes, [0xff, 0xd8, 0xff, 0xe0, 1]); // Checks that the result is as expected
  });

  test('removes the uploaded photos when a later one fails', () async { // Test: removes the uploaded photos when a later one fails
    final deleted = <Object?>[]; // The files that were deleted
    var posts = 0; // How many photos were uploaded
    final failing = storage((request) async { // A server that fails at the second photo
      if (request.method == 'DELETE') { // When files are deleted
        deleted.add(jsonDecode(request.body)); // remembers which ones
        return http.Response('{"deleted":1}', 200); // and says that it worked
      }
      return ++posts == 1 // When it is the first photo
          ? http.Response(jsonEncode({'url': '$_public/seller/abc/1.jpg'}), 200) // it works
          : http.Response('{"reason":"email-not-verified"}', 403); // otherwise it is refused
    });

    await expectLater(upload(failing, [photo('a'), photo('b')]), failsWith('verify your email')); // The message must ask to verify the email
    expect(deleted, [ // Checks that the result is as expected
      {'paths': ['seller/abc/1.jpg']} // The first photo must be deleted again
    ]);
  });

  test('every failure is a plain sentence', () async { // Test: every failure is a plain sentence
    final photos = [photo('a')]; // One photo
    await expectLater( // Waits, then checks the result
        upload(storage((_) async => throw const SocketException('x')), photos), failsWith('internet connection')); // No internet: the message says so
    await expectLater( // Waits, then checks the result
        upload(storage((_) async => http.Response('<html>', 502)), photos), failsWith('try again')); // A broken server: try again
    await expectLater( // Waits, then checks the result
        upload(storage((_) async => http.Response('{"url":"https://evil.example/1.jpg"}', 200)), photos), // A link to another website
        failsWith('try again')); // must not be accepted
    await expectLater( // Waits, then checks the result
        upload(storage((_) async => http.Response('', 200), token: null), photos), failsWith('log in')); // Without a login the message says "log in"
    await expectLater(upload(storage((_) async => http.Response('', 200)), [photo('t', [1, 2])]), // A file that is not a photo
        failsWith('not a JPEG or PNG')); // The message must say so
  });

  test('deleting never throws and skips photos stored elsewhere', () async { // Test: deleting never throws and skips photos stored elsewhere
    var calls = 0; // How often the server was asked
    final offline = storage((_) async { // A storage without internet
      calls++; // Counts the call
      throw const SocketException('x'); // Stops with this error
    });
    await offline.delete(['https://example.com/old.jpg']); // A link to another website is ignored
    expect(calls, 0); // Checks that calls is 0
    await offline.delete(['$_public/seller/abc/1.jpg']); // Deleting must not fail
    expect(calls, 1); // Checks that calls is 1
  });
}
