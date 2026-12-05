import '../../../../core/failures.dart';

class InputSanitizer {
  const InputSanitizer();

  // Pola NIK 16 digit angka
  static final RegExp _nikRegex = RegExp(r'(?:\b|\D)\d{16}(?:\b|\D)');

  // Pola nomor telepon Indonesia (diawali 08... atau +62... / 628...)
  static final RegExp _phoneRegex = RegExp(
    r'(?:\+62\s?[0-9]{8,13}|\b08[0-9]{7,12}\b|\b628[0-9]{7,12}\b)',
  );

  /// Memvalidasi input pesan pengguna.
  /// Mengembalikan [AiChatFailure] ramah jika ditemukan data sensitif,
  /// atau null jika teks aman untuk dikirim.
  Failure? validate(String text) {
    if (_nikRegex.hasMatch(text)) {
      return const AiChatFailure(
        'Pesan tidak dapat dikirim karena mengandung format NIK (16 digit). Demi keamanan dan privasi, mohon tidak menyertakan identitas pribadi.',
      );
    }

    if (_phoneRegex.hasMatch(text)) {
      return const AiChatFailure(
        'Pesan tidak dapat dikirim karena mengandung nomor telepon. Demi keamanan dan privasi, mohon tidak menyertakan kontak pribadi.',
      );
    }

    return null;
  }
}

