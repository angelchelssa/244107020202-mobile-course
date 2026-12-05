import '../../../../core/failures.dart';
import '../entities/chat_message.dart';
import '../repositories/ai_chat_repository.dart';

class SendChatMessage {
  const SendChatMessage(this._repository);

  final AiChatRepository _repository;

  Future<({ChatMessage? reply, Failure? failure})> call({
    required List<ChatMessage> history,
    required String text,
  }) {
    return _repository.sendMessage(history: history, text: text);
  }
}

