import 'package:dio/dio.dart';
import 'api_key_store.dart';

Dio buildGeminiDio(ApiKeyStore apiKeyStore) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta/',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final apiKey = await apiKeyStore.readApiKey();
        if (apiKey != null && apiKey.isNotEmpty) {
          options.headers['x-goog-api-key'] = apiKey;
        }
        handler.next(options);
      },
    ),
  );

  return dio;
}

