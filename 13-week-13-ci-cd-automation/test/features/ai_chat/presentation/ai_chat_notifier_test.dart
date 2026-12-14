import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campu_notify/core/failures.dart';
import 'package:campu_notify/features/ai_chat/domain/entities/chat_message.dart';
import 'package:campu_notify/features/ai_chat/domain/repositories/ai_chat_repository.dart';
import 'package:campu_notify/features/ai_chat/presentation/providers/ai_chat_providers.dart';

class MockAiChatRepository implements AiChatRepository {
  String? mockReplyText;
  Failure? mockFailure;
  String? storedApiKey = 'valid-key';

  @override
  Future<({ChatMessage? reply, Failure? failure})> sendMessage({
    required List<ChatMessage> history,
    required String text,
  }) async {
    if (mockFailure != null) {
      return (reply: null, failure: mockFailure);
    }

    final reply = ChatMessage(
      id: 'mock_reply_id',
      role: ChatRole.model,
      text: mockReplyText ?? 'Jawaban simulasi AI',
      timestamp: DateTime.now(),
    );
    return (reply: reply, failure: null);
  }

  @override
  Future<String?> getApiKey() async => storedApiKey;

  @override
  Future<void> saveApiKey(String apiKey) async => storedApiKey = apiKey;

  @override
  Future<void> removeApiKey() async => storedApiKey = null;
}

void main() {
  group('AiChatNotifier', () {
    late MockAiChatRepository mockRepository;
    late ProviderContainer container;

    setUp(() {
      mockRepository = MockAiChatRepository();
      container = ProviderContainer(
        overrides: [aiChatRepositoryProvider.overrideWithValue(mockRepository)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('state awal berisi daftar pesan kosong dan tidak loading', () {
      final initialState = container.read(aiChatNotifierProvider);
      expect(initialState.messages, isEmpty);
      expect(initialState.isLoading, isFalse);
      expect(initialState.hasError, isFalse);
    });

    test(
      'sendMessage menambahkan pesan user dan respon model ke dalam state',
      () async {
        mockRepository.mockReplyText =
            'Ujian akhir semester dimulai bulan depan.';

        final notifier = container.read(aiChatNotifierProvider.notifier);
        await notifier.sendMessage('Kapan UAS?');

        final state = container.read(aiChatNotifierProvider);
        expect(state.isLoading, isFalse);
        expect(state.hasError, isFalse);

        final messages = state.messages;
        expect(messages.length, equals(2));
        expect(messages[0].role, equals(ChatRole.user));
        expect(messages[0].text, equals('Kapan UAS?'));
        expect(messages[1].role, equals(ChatRole.model));
        expect(
          messages[1].text,
          equals('Ujian akhir semester dimulai bulan depan.'),
        );
      },
    );

    test('sendMessage menghasilkan errorMessage saat repository mengembalikan failure', () async {
      mockRepository.mockFailure = const AiChatFailure('Kuota habis');

      final notifier = container.read(aiChatNotifierProvider.notifier);
      await notifier.sendMessage('Halo AI');

      final state = container.read(aiChatNotifierProvider);
      expect(state.hasError, isTrue);
      expect(state.errorMessage, equals('Kuota habis'));

      // Pesan user tetap tersimpan dalam state agar tidak hilang dari UI
      expect(state.messages.length, equals(1));
      expect(state.messages.first.text, equals('Halo AI'));
    });

    test('clearChat mengosongkan riwayat pesan', () async {
      mockRepository.mockReplyText = 'Respon tes';

      final notifier = container.read(aiChatNotifierProvider.notifier);
      await notifier.sendMessage('Tes 1');

      expect(container.read(aiChatNotifierProvider).messages.length, equals(2));

      notifier.clearChat();
      expect(container.read(aiChatNotifierProvider).messages, isEmpty);
    });
  });
}
