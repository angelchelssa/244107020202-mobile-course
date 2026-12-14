import '../../../../core/failures.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/ai_chat_repository.dart';
import '../datasources/api_key_store.dart';
import '../datasources/gemini_remote_datasource.dart';

class AiChatRepositoryImpl implements AiChatRepository {
  AiChatRepositoryImpl({
    required this.remoteDataSource,
    required this.apiKeyStore,
  });

  final GeminiRemoteDataSource remoteDataSource;
  final ApiKeyStore apiKeyStore;

  @override
  Future<({ChatMessage? reply, Failure? failure})> sendMessage({
    required List<ChatMessage> history,
    required String text,
  }) async {
    try {
      final replyText = await remoteDataSource.generateContent(
        history: history,
        text: text,
      );

      final reply = ChatMessage(
        id: 'gemini_${DateTime.now().millisecondsSinceEpoch}',
        role: ChatRole.model,
        text: replyText,
        timestamp: DateTime.now(),
      );

      return (reply: reply, failure: null);
    } on Failure catch (f) {
      return (reply: null, failure: f);
    } catch (e) {
      return (
        reply: null,
        failure: AiChatFailure(e.toString().replaceFirst('Exception: ', '')),
      );
    }
  }

  @override
  Future<String?> getApiKey() => apiKeyStore.readApiKey();

  @override
  Future<void> saveApiKey(String apiKey) => apiKeyStore.saveApiKey(apiKey);

  @override
  Future<void> removeApiKey() => apiKeyStore.clearApiKey();
}
