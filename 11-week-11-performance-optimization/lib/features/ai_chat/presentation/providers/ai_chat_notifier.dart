import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/chat_message.dart';
import 'ai_chat_providers.dart';

class AiChatState {
  const AiChatState({
    this.messages = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<ChatMessage> messages;
  final bool isLoading;
  final String? errorMessage;

  bool get hasError => errorMessage != null;

  AiChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AiChatNotifier extends Notifier<AiChatState> {
  @override
  AiChatState build() {
    return const AiChatState();
  }

  Future<void> sendMessage(String text) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) return;

    final userMessage = ChatMessage(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      role: ChatRole.user,
      text: trimmedText,
      timestamp: DateTime.now(),
    );

    final currentMessages = state.messages;
    final updatedHistory = [...currentMessages, userMessage];

    // Tampilkan pesan pengguna seketika, aktifkan status loading, bersihkan pesan error lama
    state = state.copyWith(
      messages: updatedHistory,
      isLoading: true,
      clearError: true,
    );

    try {
      final useCase = ref.read(sendChatMessageUseCaseProvider);
      final result = await useCase(
        history: currentMessages,
        text: trimmedText,
      );

      if (result.failure != null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: result.failure!.message,
        );
        return;
      }

      if (result.reply != null) {
        state = state.copyWith(
          messages: [...updatedHistory, result.reply!],
          isLoading: false,
          clearError: true,
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void clearChat() {
    state = const AiChatState();
  }
}
