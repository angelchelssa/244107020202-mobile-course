import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campu_notify/features/ai_chat/data/datasources/api_key_store.dart';
import 'package:campu_notify/features/ai_chat/data/datasources/gemini_dio_client.dart';

import '../../../../helpers/mock_http_client_adapter.dart';
import '../../../../helpers/mock_storage.dart';

void main() {
  group('buildGeminiDio', () {
    late FlutterSecureStorage storage;
    late ApiKeyStore store;

    setUp(() {
      storage = setupMockSecureStorage();
      store = ApiKeyStore(storage: storage);
    });

    test('memiliki konfigurasi baseUrl dan timeout yang tepat', () {
      final dio = buildGeminiDio(store);

      expect(
        dio.options.baseUrl,
        equals('https://generativelanguage.googleapis.com/v1beta/'),
      );
      expect(dio.options.connectTimeout, equals(const Duration(seconds: 15)));
      expect(dio.options.receiveTimeout, equals(const Duration(seconds: 30)));
    });

    test('menyisipkan header x-goog-api-key dan TIDAK ada header Authorization Bearer', () async {
      await store.saveApiKey('secret-google-api-key');
      final dio = buildGeminiDio(store);

      RequestOptions? interceptedOptions;

      dio.httpClientAdapter = MockHttpClientAdapter((options) async {
        interceptedOptions = options;
        return ResponseBody.fromString(
          jsonEncode({'dummy': true}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      await dio.get('test');

      expect(interceptedOptions, isNotNull);
      expect(
        interceptedOptions!.headers['x-goog-api-key'],
        equals('secret-google-api-key'),
      );
      // Memastikan Bearer token kampus TIDAK bocor ke server Google
      expect(interceptedOptions!.headers['Authorization'], isNull);
    });
  });
}
