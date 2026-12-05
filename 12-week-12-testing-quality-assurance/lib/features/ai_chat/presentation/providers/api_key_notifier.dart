import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_chat_providers.dart';

class ApiKeyNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final key = await ref.watch(manageApiKeyUseCaseProvider).getApiKey();
    return key != null && key.trim().isNotEmpty;
  }

  Future<void> saveApiKey(String key) async {
    state = const AsyncLoading();
    try {
      await ref.read(manageApiKeyUseCaseProvider).saveApiKey(key);
      state = const AsyncData(true);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> removeApiKey() async {
    state = const AsyncLoading();
    try {
      await ref.read(manageApiKeyUseCaseProvider).removeApiKey();
      state = const AsyncData(false);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

