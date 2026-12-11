import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/api_key_store.dart';
import '../../data/datasources/daily_usage_store.dart';
import '../../data/datasources/gemini_dio_client.dart';
import '../../data/datasources/gemini_remote_datasource.dart';
import '../../data/repositories/ai_chat_repository_impl.dart';
import '../../domain/repositories/ai_chat_repository.dart';
import '../../domain/usecases/manage_api_key.dart';
import '../../domain/usecases/send_chat_message.dart';
import 'ai_chat_notifier.dart';
import 'api_key_notifier.dart';

final apiKeyStoreProvider = Provider<ApiKeyStore>((ref) {
  return ApiKeyStore();
});

final dailyUsageStoreProvider = Provider<DailyUsageStore>((ref) {
  return DailyUsageStore();
});

final geminiDioProvider = Provider<Dio>((ref) {
  final keyStore = ref.watch(apiKeyStoreProvider);
  return buildGeminiDio(keyStore);
});

final geminiRemoteDataSourceProvider = Provider<GeminiRemoteDataSource>((ref) {
  return GeminiRemoteDataSourceImpl(
    dio: ref.watch(geminiDioProvider),
    apiKeyStore: ref.watch(apiKeyStoreProvider),
    dailyUsageStore: ref.watch(dailyUsageStoreProvider),
  );
});

final aiChatRepositoryProvider = Provider<AiChatRepository>((ref) {
  return AiChatRepositoryImpl(
    remoteDataSource: ref.watch(geminiRemoteDataSourceProvider),
    apiKeyStore: ref.watch(apiKeyStoreProvider),
  );
});

final sendChatMessageUseCaseProvider = Provider<SendChatMessage>((ref) {
  return SendChatMessage(ref.watch(aiChatRepositoryProvider));
});

final manageApiKeyUseCaseProvider = Provider<ManageApiKey>((ref) {
  return ManageApiKey(ref.watch(aiChatRepositoryProvider));
});

final apiKeyStatusProvider = AsyncNotifierProvider<ApiKeyNotifier, bool>(
  ApiKeyNotifier.new,
);

final aiChatNotifierProvider = NotifierProvider<AiChatNotifier, AiChatState>(
  AiChatNotifier.new,
);
