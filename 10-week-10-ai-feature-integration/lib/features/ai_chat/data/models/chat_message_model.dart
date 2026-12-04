import '../../domain/entities/chat_message.dart';

class ChatMessageModel extends ChatMessage {
  const ChatMessageModel({
    required super.id,
    required super.role,
    required super.text,
    required super.timestamp,
  });

  factory ChatMessageModel.fromEntity(ChatMessage entity) {
    return ChatMessageModel(
      id: entity.id,
      role: entity.role,
      text: entity.text,
      timestamp: entity.timestamp,
    );
  }

  Map<String, dynamic> toGeminiContent() {
    return {
      'role': role == ChatRole.user ? 'user' : 'model',
      'parts': [
        {'text': text}
      ],
    };
  }
}

