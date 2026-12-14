import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campu_notify/features/ai_chat/ai_chat_constants.dart';
import 'package:campu_notify/features/ai_chat/presentation/pages/ai_chat_page.dart';
import 'package:campu_notify/features/ai_chat/presentation/providers/ai_chat_providers.dart';
import 'package:campu_notify/features/ai_chat/presentation/providers/api_key_notifier.dart';

class FakeApiKeyNotifier extends ApiKeyNotifier {
  FakeApiKeyNotifier(this._hasKey);
  final bool _hasKey;

  @override
  Future<bool> build() async => _hasKey;
}

void main() {
  group('AiChatPage Widget Test', () {
    testWidgets('menampilkan banner peringatan saat belum ada API key', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiKeyStatusProvider.overrideWith(() => FakeApiKeyNotifier(false)),
          ],
          child: const MaterialApp(home: AiChatPage()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Campus AI Assistant'), findsOneWidget);
      expect(find.text('Powered by $kGeminiModel'), findsOneWidget);
      expect(
        find.text(
          'API Key Gemini belum disetel. Atur kunci Anda untuk mulai mengobrol.',
        ),
        findsOneWidget,
      );
      expect(find.text('Atur Sekarang'), findsOneWidget);
      expect(find.text('Selamat Datang di Campus AI!'), findsOneWidget);
    });

    testWidgets(
      'tidak menampilkan banner peringatan saat API key sudah disetel',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiKeyStatusProvider.overrideWith(() => FakeApiKeyNotifier(true)),
            ],
            child: const MaterialApp(home: AiChatPage()),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text(
            'API Key Gemini belum disetel. Atur kunci Anda untuk mulai mengobrol.',
          ),
          findsNothing,
        );
        expect(find.text('Selamat Datang di Campus AI!'), findsOneWidget);
      },
    );
  });
}
