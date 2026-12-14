import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campu_notify/features/ai_chat/ai_chat_constants.dart';
import 'package:campu_notify/features/ai_chat/data/datasources/daily_usage_store.dart';

import '../../../../helpers/mock_storage.dart';

void main() {
  group('DailyUsageStore', () {
    late FlutterSecureStorage storage;
    late DateTime simulatedDate;

    setUp(() {
      storage = setupMockSecureStorage();
      simulatedDate = DateTime(2026, 11, 9);
    });

    DailyUsageStore buildStore() {
      return DailyUsageStore(
        storage: storage,
        nowProvider: () => simulatedDate,
      );
    }

    test('getTodayUsage mengembalikan 0 di awal', () async {
      final store = buildStore();
      expect(await store.getTodayUsage(), equals(0));
      expect(await store.hasRemainingQuota(), isTrue);
    });

    test(
      'incrementUsage menambah jumlah penggunaan pada tanggal yang sama',
      () async {
        final store = buildStore();

        await store.incrementUsage();
        await store.incrementUsage();

        expect(await store.getTodayUsage(), equals(2));
        expect(await store.hasRemainingQuota(), isTrue);
      },
    );

    test('hasRemainingQuota mengembalikan false saat telah mencapai batas kDailyMessageLimit', () async {
      final store = buildStore();

      for (int i = 0; i < kDailyMessageLimit; i++) {
        expect(await store.hasRemainingQuota(), isTrue);
        await store.incrementUsage();
      }

      expect(await store.getTodayUsage(), equals(kDailyMessageLimit));
      expect(await store.hasRemainingQuota(), isFalse);
    });

    test(
      'reset penggunaan secara otomatis ketika berganti hari/tanggal baru',
      () async {
        final store = buildStore();

        // Gunakan kuota pada hari ini sampai batas maksimal
        for (int i = 0; i < kDailyMessageLimit; i++) {
          await store.incrementUsage();
        }
        expect(await store.hasRemainingQuota(), isFalse);

        // Simulasikan pergantian hari berikutnya
        simulatedDate = simulatedDate.add(const Duration(days: 1));

        // Harus kembali 0 dan kuota tersedia lagi
        expect(await store.getTodayUsage(), equals(0));
        expect(await store.hasRemainingQuota(), isTrue);
      },
    );
  });
}
