import 'package:flutter_test/flutter_test.dart';
import 'package:campu_notify/core/failures.dart';
import 'package:campu_notify/features/ai_chat/domain/services/input_sanitizer.dart';

void main() {
  group('InputSanitizer', () {
    late InputSanitizer sanitizer;

    setUp(() {
      sanitizer = const InputSanitizer();
    });

    test('mengizinkan teks normal tanpa data sensitif', () {
      final result = sanitizer.validate(
        'Kapan batas akhir pengisian KRS semester ganjil?',
      );
      expect(result, isNull);
    });

    test('menolak teks yang memuat nomor NIK 16 digit', () {
      final result = sanitizer.validate(
        'Ini NIK saya: 3507123456780001, mohon dicek datanya.',
      );

      expect(result, isNotNull);
      expect(result, isA<AiChatFailure>());
      expect(result?.message, contains('NIK (16 digit)'));
    });

    test('menolak teks yang memuat nomor telepon Indonesia diawali 08', () {
      final result = sanitizer.validate(
        'Hubungi saya di 081234567890 untuk konfirmasi.',
      );

      expect(result, isNotNull);
      expect(result, isA<AiChatFailure>());
      expect(result?.message, contains('nomor telepon'));
    });

    test('menolak teks yang memuat nomor telepon Indonesia diawali +62', () {
      final result = sanitizer.validate('Nomor WhatsApp saya +6281234567899.');

      expect(result, isNotNull);
      expect(result, isA<AiChatFailure>());
      expect(result?.message, contains('nomor telepon'));
    });
  });
}
