import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campu_notify/features/auth/data/token_store.dart';
import 'package:campu_notify/features/ai_chat/data/datasources/api_key_store.dart';

import '../../../helpers/mock_storage.dart';

void main() {
  group('TokenStore', () {
    late FlutterSecureStorage sharedStorage;
    late TokenStore tokenStore;
    late ApiKeyStore apiKeyStore;

    setUp(() {
      sharedStorage = setupMockSecureStorage();
      tokenStore = TokenStore(storage: sharedStorage);
      apiKeyStore = ApiKeyStore(storage: sharedStorage);
    });

    test('save dan read token kampus bekerja dengan baik', () async {
      await tokenStore.save(access: 'campus_acc', refresh: 'campus_ref');

      expect(await tokenStore.readAccess(), equals('campus_acc'));
      expect(await tokenStore.readRefresh(), equals('campus_ref'));
    });

    test('setelah clear(), gemini_api_key yang disimpan lewat ApiKeyStore pada storage yang sama masih ada', () async {
      // Simpan token auth kampus
      await tokenStore.save(
        access: 'campus_access_123',
        refresh: 'campus_refresh_123',
      );

      // Simpan Gemini API Key pada storage yang sama
      await apiKeyStore.saveApiKey('ai_gemini_key_xyz');

      // Pastikan kedua jenis key tersimpan
      expect(await tokenStore.readAccess(), equals('campus_access_123'));
      expect(await apiKeyStore.readApiKey(), equals('ai_gemini_key_xyz'));

      // Eksekusi clear() pada TokenStore (misal saat logout kampus)
      await tokenStore.clear();

      // Token kampus harus sudah terhapus
      expect(await tokenStore.readAccess(), isNull);
      expect(await tokenStore.readRefresh(), isNull);

      // gemini_api_key harus TETAP ADA di storage yang sama
      final retainedApiKey = await apiKeyStore.readApiKey();
      expect(retainedApiKey, equals('ai_gemini_key_xyz'));
    });
  });
}
