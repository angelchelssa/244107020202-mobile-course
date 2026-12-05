import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiKeyStore {
  ApiKeyStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _geminiApiKey = 'gemini_api_key';

  Future<void> saveApiKey(String key) async {
    await _storage.write(key: _geminiApiKey, value: key.trim());
  }

  Future<String?> readApiKey() => _storage.read(key: _geminiApiKey);

  Future<void> clearApiKey() => _storage.delete(key: _geminiApiKey);
}

