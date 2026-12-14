import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/ai_chat_providers.dart';
import '../../ai_chat_constants.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_input_field.dart';

class AiChatPage extends ConsumerStatefulWidget {
  const AiChatPage({super.key});

  @override
  ConsumerState<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends ConsumerState<AiChatPage> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final keyStatus = ref.watch(apiKeyStatusProvider);
    final hasKey = keyStatus.value ?? false;
    final chatState = ref.watch(aiChatNotifierProvider);

    ref.listen(aiChatNotifierProvider, (_, next) {
      if (next.messages.isNotEmpty) {
        _scrollToBottom();
      }
    });

    final messages = chatState.messages;
    final isLoading = chatState.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Campus AI Assistant', style: TextStyle(fontSize: 18)),
            Text(
              'Powered by $kGeminiModel',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          if (messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Bersihkan Percakapan',
              onPressed: () {
                ref.read(aiChatNotifierProvider.notifier).clearChat();
              },
            ),
          IconButton(
            icon: const Icon(Icons.key_rounded),
            tooltip: 'Pengaturan API Key',
            onPressed: () => context.push('/ai-chat/settings'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Banner jika belum input API Key
          if (!hasKey && !keyStatus.isLoading)
            Container(
              width: double.infinity,
              color: Colors.amber.shade100,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'API Key Gemini belum disetel. Atur kunci Anda untuk mulai mengobrol.',
                      style: TextStyle(fontSize: 13, color: Colors.black87),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/ai-chat/settings'),
                    child: const Text('Atur Sekarang'),
                  ),
                ],
              ),
            ),

          // Pesan Error jika terjadi kegagalan (Timeout, 401/403, 429, Jaringan)
          if (chatState.hasError)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${chatState.errorMessage}',
                      style: TextStyle(
                        color: Colors.red.shade900,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Area Daftar Percakapan
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.smart_toy_outlined,
                            size: 64,
                            color: Theme.of(context).colorScheme.primary
                                .withAlpha(150),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Selamat Datang di Campus AI!',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Ajukan pertanyaan seputar perkuliahan, jadwal, tugas, atau informasi kampus.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              ActionChip(
                                label: const Text('Tips belajar ujian akhir'),
                                onPressed: hasKey
                                    ? () => ref
                                          .read(aiChatNotifierProvider.notifier)
                                          .sendMessage(
                                            'Berikan tips efektif menghadapi ujian akhir semester!',
                                          )
                                    : null,
                              ),
                              ActionChip(
                                label: const Text(
                                  'Cara mengatur jadwal kuliah',
                                ),
                                onPressed: hasKey
                                    ? () => ref
                                          .read(aiChatNotifierProvider.notifier)
                                          .sendMessage(
                                            'Bagaimana cara menyusun manajemen waktu kuliah yang baik?',
                                          )
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      return ChatBubble(message: messages[index]);
                    },
                  ),
          ),

          // Indikator AI sedang berpikir
          if (isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Gemini sedang menyusun jawaban...',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),

          // Input field
          ChatInputField(
            isLoading: isLoading,
            onSend: (text) {
              if (!hasKey) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'Harap konfigurasikan API Key Gemini terlebih dahulu.',
                    ),
                    action: SnackBarAction(
                      label: 'Buka Pengaturan',
                      onPressed: () => context.push('/ai-chat/settings'),
                    ),
                  ),
                );
                return;
              }
              ref.read(aiChatNotifierProvider.notifier).sendMessage(text);
            },
          ),
        ],
      ),
    );
  }
}
