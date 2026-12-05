import '../entities/campus_task.dart';

/// Fungsi murni sederhana sesuai materi dasar codelab:
/// memeriksa apakah judul tugas berisi teks setelah spasi tepi dihapus.
bool isValidTaskTitle(String value) {
  return value.trim().isNotEmpty;
}

/// Exception domain khusus saat input tugas melanggar aturan validasi.
class TaskValidationException implements Exception {
  const TaskValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Validator aturan bisnis judul tugas kampus beserta kasus tepi.
class TaskTitleValidator {
  const TaskTitleValidator({
    this.minLength = 3,
    this.maxLength = 100,
  });

  final int minLength;
  final int maxLength;

  String normalize(String raw) => raw.trim();

  /// Mengembalikan pesan kesalahan jika tidak valid, atau `null` jika valid.
  String? validate(
    String raw, {
    List<CampusTask> existingTasks = const [],
  }) {
    if (!isValidTaskTitle(raw)) {
      return 'Judul tugas tidak boleh kosong.';
    }

    final normalized = normalize(raw);
    if (normalized.length < minLength) {
      return 'Judul tugas minimal $minLength karakter.';
    }

    if (normalized.length > maxLength) {
      return 'Judul tugas maksimal $maxLength karakter.';
    }

    final lower = normalized.toLowerCase();
    final hasActiveDuplicate = existingTasks.any(
      (task) => !task.isCompleted && task.title.trim().toLowerCase() == lower,
    );
    if (hasActiveDuplicate) {
      return 'Tugas aktif dengan judul yang sama sudah ada.';
    }

    return null;
  }
}
