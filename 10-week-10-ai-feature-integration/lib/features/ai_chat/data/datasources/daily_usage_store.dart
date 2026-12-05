import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../ai_chat_constants.dart';

class DailyUsageStore {
  DailyUsageStore({
    FlutterSecureStorage? storage,
    DateTime Function()? nowProvider,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _nowProvider = nowProvider ?? DateTime.now;

  final FlutterSecureStorage _storage;
  final DateTime Function() _nowProvider;

  static const _dateKey = 'ai_chat_usage_date';
  static const _countKey = 'ai_chat_usage_count';

  String _formatDate(DateTime dt) {
    final y = dt.year.toString();
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Membaca jumlah pesan yang telah dikirim hari ini.
  /// Jika tanggal yang tersimpan berbeda dengan hari ini, reset counter ke 0.
  Future<int> getTodayUsage() async {
    final today = _formatDate(_nowProvider());
    final storedDate = await _storage.read(key: _dateKey);

    if (storedDate != today) {
      return 0;
    }

    final countStr = await _storage.read(key: _countKey);
    return int.tryParse(countStr ?? '0') ?? 0;
  }

  /// Mengecek apakah masih dalam batas kuota harian.
  Future<bool> hasRemainingQuota() async {
    final usage = await getTodayUsage();
    return usage < kDailyMessageLimit;
  }

  /// Menambah 1 hitungan penggunaan pesan hari ini.
  Future<void> incrementUsage() async {
    final today = _formatDate(_nowProvider());
    final current = await getTodayUsage();

    await _storage.write(key: _dateKey, value: today);
    await _storage.write(key: _countKey, value: (current + 1).toString());
  }

  /// Mereset penggunaan untuk keperluan pengujian.
  Future<void> resetUsage() async {
    await _storage.delete(key: _dateKey);
    await _storage.delete(key: _countKey);
  }
}

