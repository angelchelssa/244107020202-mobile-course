import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campu_notify/core/failures.dart';
import 'package:campu_notify/features/ai_chat/ai_chat_constants.dart';
import 'package:campu_notify/features/ai_chat/data/datasources/api_key_store.dart';
import 'package:campu_notify/features/ai_chat/data/datasources/daily_usage_store.dart';
import 'package:campu_notify/features/ai_chat/data/datasources/gemini_remote_datasource.dart';
import 'package:campu_notify/features/ai_chat/domain/entities/chat_message.dart';
import 'package:campu_notify/features/ai_chat/domain/services/input_sanitizer.dart';

import '../../../../helpers/mock_http_client_adapter.dart';
import '../../../../helpers/mock_storage.dart';

void main() {
  group('GeminiRemoteDataSourceImpl', () {
    late FlutterSecureStorage storage;
    late ApiKeyStore apiKeyStore;
    late DailyUsageStore dailyUsageStore;
    late Dio dio;
    late GeminiRemoteDataSourceImpl dataSource;

    setUp(() {
      storage = setupMockSecureStorage();
      apiKeyStore = ApiKeyStore(storage: storage);
      dailyUsageStore = DailyUsageStore(storage: storage);
      dio = Dio(
        BaseOptions(
          baseUrl: 'https://generativelanguage.googleapis.com/v1beta/',
        ),
      );
      dataSource = GeminiRemoteDataSourceImpl(
        dio: dio,
        apiKeyStore: apiKeyStore,
        dailyUsageStore: dailyUsageStore,
        inputSanitizer: const InputSanitizer(),
      );
    });

    test('melempar AiChatFailure jika API key belum diatur', () async {
      expect(
        () => dataSource.generateContent(history: [], text: 'Halo'),
        throwsA(
          isA<AiChatFailure>().having(
            (f) => f.message,
            'message',
            contains('API Key Gemini belum diatur'),
          ),
        ),
      );
    });

    test('generateContent berhasil memanggil kGeminiModel dan mengembalikan respon teks (200 OK)', () async {
      await apiKeyStore.saveApiKey('valid-key');

      Map<String, dynamic>? capturedPayload;
      String? capturedPath;

      dio.httpClientAdapter = MockHttpClientAdapter((options) async {
        capturedPath = options.path;
        capturedPayload = options.data as Map<String, dynamic>;

        final mockResponse = {
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text': 'Halo! Saya asisten AI Campus Notify. Ada yang bisa dibantu?',
                  },
                ],
                'role': 'model',
              },
              'finishReason': 'STOP',
            },
          ],
        };

        return ResponseBody.fromString(
          jsonEncode(mockResponse),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final result = await dataSource.generateContent(
        history: [
          ChatMessage(
            id: '1',
            role: ChatRole.user,
            text: 'Hai',
            timestamp: DateTime.now(),
          ),
          ChatMessage(
            id: '2',
            role: ChatRole.model,
            text: 'Halo!',
            timestamp: DateTime.now(),
          ),
        ],
        text: 'Kapan jadwal KRS?',
      );

      expect(
        result,
        equals('Halo! Saya asisten AI Campus Notify. Ada yang bisa dibantu?'),
      );
      // Memastikan rujukan ke kGeminiModel konstanta
      expect(capturedPath, equals('models/$kGeminiModel:generateContent'));
      expect(capturedPayload, isNotNull);
      expect(capturedPayload!['systemInstruction'], isNotNull);
      final contents = capturedPayload!['contents'] as List<dynamic>;
      expect(contents.length, equals(3));
      expect(contents.last['parts'][0]['text'], equals('Kapan jadwal KRS?'));

      // Memastikan penggunaan harian bertambah
      expect(await dailyUsageStore.getTodayUsage(), equals(1));
    });

    test(
      'respon 200 dengan candidates kosong mengembalikan Failure ramah',
      () async {
        await apiKeyStore.saveApiKey('valid-key');

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'candidates': []}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        expect(
          () => dataSource.generateContent(history: [], text: 'Halo'),
          throwsA(
            isA<AiChatFailure>().having(
              (f) => f.message,
              'message',
              contains('Model tidak menghasilkan respon'),
            ),
          ),
        );
      },
    );

    test('respon 200 dengan promptFeedback.blockReason mengembalikan Failure ramah', () async {
      await apiKeyStore.saveApiKey('valid-key');

      dio.httpClientAdapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'promptFeedback': {'blockReason': 'SAFETY'},
            'candidates': [],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      expect(
        () => dataSource.generateContent(
          history: [],
          text: 'Pertanyaan sensitif',
        ),
        throwsA(
          isA<AiChatFailure>().having(
            (f) => f.message,
            'message',
            contains('kebijakan keamanan: SAFETY'),
          ),
        ),
      );
    });

    test('memetakan status 400 ke AiChatFailure("Permintaan tidak valid atau API key salah.")', () async {
      await apiKeyStore.saveApiKey('bad-key');

      dio.httpClientAdapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'error': {'message': 'INVALID_ARGUMENT'},
          }),
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      expect(
        () => dataSource.generateContent(history: [], text: 'Halo'),
        throwsA(
          isA<AiChatFailure>().having(
            (f) => f.message,
            'message',
            equals('Permintaan tidak valid atau API key salah.'),
          ),
        ),
      );
    });

    test(
      'InputSanitizer menolak NIK 16 digit dan request TIDAK dikirim ke API',
      () async {
        await apiKeyStore.saveApiKey('valid-key');

        bool requestSent = false;
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          requestSent = true;
          return ResponseBody.fromString('{}', 200);
        });

        expect(
          () => dataSource.generateContent(
            history: [],
            text: 'Tolong cek NIK saya 3201234567890001 apakah terdaftar?',
          ),
          throwsA(
            isA<AiChatFailure>().having(
              (f) => f.message,
              'message',
              contains('NIK (16 digit)'),
            ),
          ),
        );

        expect(requestSent, isFalse);
      },
    );

    test('InputSanitizer menolak nomor telepon Indonesia dan request TIDAK dikirim ke API', () async {
      await apiKeyStore.saveApiKey('valid-key');

      bool requestSent = false;
      dio.httpClientAdapter = MockHttpClientAdapter((options) async {
        requestSent = true;
        return ResponseBody.fromString('{}', 200);
      });

      expect(
        () => dataSource.generateContent(
          history: [],
          text: 'Nomor saya 0812345678912 tolong dihubungi ya.',
        ),
        throwsA(
          isA<AiChatFailure>().having(
            (f) => f.message,
            'message',
            contains('nomor telepon'),
          ),
        ),
      );

      expect(requestSent, isFalse);
    });

    test('Batas harian 20 pesan tercapai: mengembalikan Failure ramah dan request TIDAK dikirim', () async {
      await apiKeyStore.saveApiKey('valid-key');

      // Penuhi kuota 20 pesan
      for (int i = 0; i < kDailyMessageLimit; i++) {
        await dailyUsageStore.incrementUsage();
      }

      bool requestSent = false;
      dio.httpClientAdapter = MockHttpClientAdapter((options) async {
        requestSent = true;
        return ResponseBody.fromString('{}', 200);
      });

      expect(
        () => dataSource.generateContent(history: [], text: 'Pertanyaan ke-21'),
        throwsA(
          isA<AiChatFailure>().having(
            (f) => f.message,
            'message',
            contains(
              'Batas harian pengiriman pesan AI (20 pesan per hari) telah tercapai',
            ),
          ),
        ),
      );

      expect(requestSent, isFalse);
    });

    test('Riwayat yang dikirim ke API maksimal 12 pesan terakhir', () async {
      await apiKeyStore.saveApiKey('valid-key');

      // Buat 15 pesan di history
      final fifteenHistoryMessages = List.generate(
        15,
        (i) => ChatMessage(
          id: 'hist_$i',
          role: i.isEven ? ChatRole.user : ChatRole.model,
          text: 'Pesan ke-$i',
          timestamp: DateTime.now(),
        ),
      );

      Map<String, dynamic>? capturedPayload;

      dio.httpClientAdapter = MockHttpClientAdapter((options) async {
        capturedPayload = options.data as Map<String, dynamic>;
        final mockResponse = {
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'Jawaban respons'},
                ],
                'role': 'model',
              },
            },
          ],
        };
        return ResponseBody.fromString(
          jsonEncode(mockResponse),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      await dataSource.generateContent(
        history: fifteenHistoryMessages,
        text: 'Pesan baru saat ini',
      );

      expect(capturedPayload, isNotNull);
      final contents = capturedPayload!['contents'] as List<dynamic>;

      // 12 riwayat terakhir + 1 pesan baru saat ini = 13 total items di contents
      expect(contents.length, equals(13));

      // Item pertama harus riwayat ke-3 (karena 15 - 12 = indeks 3)
      expect(contents.first['parts'][0]['text'], equals('Pesan ke-3'));
      // Item terakhir harus pesan baru saat ini
      expect(contents.last['parts'][0]['text'], equals('Pesan baru saat ini'));
    });

    test(
      'memetakan HTTP 401/403 ke AiChatFailure (Kunci tidak valid)',
      () async {
        await apiKeyStore.saveApiKey('invalid-key');

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'error': {'message': 'API_KEY_INVALID'},
            }),
            403,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        expect(
          () => dataSource.generateContent(history: [], text: 'Halo'),
          throwsA(
            isA<AiChatFailure>().having(
              (f) => f.message,
              'message',
              contains('API Key Gemini tidak valid'),
            ),
          ),
        );
      },
    );

    test(
      'memetakan HTTP 429 ke AiChatFailure (Batas kuota / rate limit)',
      () async {
        await apiKeyStore.saveApiKey('valid-key');

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'error': {'message': 'RESOURCE_EXHAUSTED'},
            }),
            429,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        expect(
          () => dataSource.generateContent(history: [], text: 'Halo'),
          throwsA(
            isA<AiChatFailure>().having(
              (f) => f.message,
              'message',
              contains('Batas kuota Gemini tercapai'),
            ),
          ),
        );
      },
    );

    test('memetakan connection timeout ke NetworkFailure', () async {
      await apiKeyStore.saveApiKey('valid-key');

      dio.httpClientAdapter = MockHttpClientAdapter((options) async {
        throw DioException.connectionTimeout(
          timeout: const Duration(seconds: 15),
          requestOptions: options,
        );
      });

      expect(
        () => dataSource.generateContent(history: [], text: 'Halo'),
        throwsA(
          isA<NetworkFailure>().having(
            (f) => f.message,
            'message',
            contains('batas waktu habis'),
          ),
        ),
      );
    });

    test(
      'memetakan connection error (jaringan mati) ke NetworkFailure',
      () async {
        await apiKeyStore.saveApiKey('valid-key');

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'No internet connection',
          );
        });

        expect(
          () => dataSource.generateContent(history: [], text: 'Halo'),
          throwsA(
            isA<NetworkFailure>().having(
              (f) => f.message,
              'message',
              contains('Tidak dapat terhubung ke jaringan internet'),
            ),
          ),
        );
      },
    );

    test(
      'memetakan HTTP 500 (gangguan server Google) ke AiChatFailure',
      () async {
        await apiKeyStore.saveApiKey('valid-key');

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'error': {'message': 'Internal Server Error'},
            }),
            500,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        expect(
          () => dataSource.generateContent(history: [], text: 'Halo'),
          throwsA(
            isA<AiChatFailure>().having(
              (f) => f.message,
              'message',
              contains('Server Gemini sedang mengalami gangguan'),
            ),
          ),
        );
      },
    );
  });
}
