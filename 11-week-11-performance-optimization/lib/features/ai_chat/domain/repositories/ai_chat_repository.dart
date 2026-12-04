import '../../../../core/failures.dart';
import '../entities/chat_message.dart';

abstract class AiChatRepository {
  Future<({ChatMessage? reply, Failure? failure})> sendMessage({
    required List<ChatMessage> history,
    required String text,
  });

  Future<String?> getApiKey();
  Future<void> saveApiKey(String apiKey);
  Future<void> removeApiKey();
}

