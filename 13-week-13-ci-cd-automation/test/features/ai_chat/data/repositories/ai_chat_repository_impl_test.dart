import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campu_notify/core/failures.dart';
import 'package:campu_notify/features/ai_chat/data/datasources/api_key_store.dart';
import 'package:campu_notify/features/ai_chat/data/datasources/gemini_remote_datasource.dart';
import 'package:campu_notify/features/ai_chat/data/repositories/ai_chat_repository_impl.dart';
import 'package:campu_notify/features/ai_chat/domain/entities/chat_message.dart';

import '../../../../helpers/mock_storage.dart';

class FakeGeminiRemoteDataSource implements GeminiRemoteDataSource {
  String? mockResponse;
  Failure? mockFailure;
  List<ChatMessage>? capturedHistory;
  String? capturedText;

  @override
  Future<String> generateContent({
    required List<ChatMessage> history,
    required String text,
    String? model,
  }) async {
    capturedHistory = history;
    capturedText = text;

    if (mockFailure != null) {
      throw mockFailure!;
    }
    return mockResponse ?? 'Default AI reply';
  }
}

void main() {
  group('AiChatRepositoryImpl', () {
    late FlutterSecureStorage storage;
    late ApiKeyStore apiKeyStore;
    late FakeGeminiRemoteDataSource remoteDataSource;
    late AiChatRepositoryImpl repository;

    setUp(() {
      storage = setupMockSecureStorage();
      apiKeyStore = ApiKeyStore(storage: storage);
      remoteDataSource = FakeGeminiRemoteDataSource();
      repository = AiChatRepositoryImpl(
        remoteDataSource: remoteDataSource,
        apiKeyStore: apiKeyStore,
      );
    });

    test('sendMessage berhasil mengembalikan ChatMessage bertipe model dan failure null', () async {
      remoteDataSource.mockResponse =
          'Jadwal KRS dimulai Senin depan pukul 08.00.';

      final result = await repository.sendMessage(
        history: [],
        text: 'Kapan KRS?',
      );

      expect(result.failure, isNull);
      expect(result.reply, isNotNull);
      expect(result.reply!.role, equals(ChatRole.model));
      expect(
        result.reply!.text,
        equals('Jadwal KRS dimulai Senin depan pukul 08.00.'),
      );
      expect(remoteDataSource.capturedText, equals('Kapan KRS?'));
    });

    test('sendMessage mengembalikan failure saat remote data source melempar Failure', () async {
      remoteDataSource.mockFailure = const AiChatFailure('API Key tidak valid');

      final result = await repository.sendMessage(history: [], text: 'Halo');

      expect(result.reply, isNull);
      expect(result.failure, isA<AiChatFailure>());
      expect(result.failure?.message, equals('API Key tidak valid'));
    });

    test(
      'saveApiKey, getApiKey, dan removeApiKey bekerja sesuai kontrak',
      () async {
        expect(await repository.getApiKey(), isNull);

        await repository.saveApiKey('ai-key-456');
        expect(await repository.getApiKey(), equals('ai-key-456'));

        await repository.removeApiKey();
        expect(await repository.getApiKey(), isNull);
      },
    );
  });
}
