import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campu_notify/features/ai_chat/data/datasources/api_key_store.dart';

import '../../../../helpers/mock_storage.dart';

void main() {
  group('ApiKeyStore', () {
    late FlutterSecureStorage storage;
    late ApiKeyStore store;

    setUp(() {
      storage = setupMockSecureStorage();
      store = ApiKeyStore(storage: storage);
    });

    test(
      'readApiKey mengembalikan null saat belum ada key yang disimpan',
      () async {
        final key = await store.readApiKey();
        expect(key, isNull);
      },
    );

    test('saveApiKey menyimpan key dan readApiKey mengembalikannya', () async {
      await store.saveApiKey('test-gemini-key-123');

      final key = await store.readApiKey();
      expect(key, equals('test-gemini-key-123'));
    });

    test('saveApiKey melakukan trim pada spasi di awal dan akhir', () async {
      await store.saveApiKey('   my-key-with-spaces   ');

      final key = await store.readApiKey();
      expect(key, equals('my-key-with-spaces'));
    });

    test(
      'clearApiKey menghapus hanya key gemini tanpa mempengaruhi key lain',
      () async {
        // Simpan key kampus dan key gemini
        await storage.write(key: 'access_token', value: 'campus-token');
        await store.saveApiKey('gemini-key');

        await store.clearApiKey();

        expect(await store.readApiKey(), isNull);
        // Key kampus harus tetap ada
        expect(await storage.read(key: 'access_token'), equals('campus-token'));
      },
    );
  });
}
