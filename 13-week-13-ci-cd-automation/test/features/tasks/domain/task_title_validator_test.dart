import 'package:campu_notify/features/tasks/domain/entities/campus_task.dart';
import 'package:campu_notify/features/tasks/domain/services/task_title_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isValidTaskTitle', () {
    test('menerima judul yang berisi teks', () {
      // Arrange
      const input = 'Belajar Flutter';

      // Act
      final result = isValidTaskTitle(input);

      // Assert
      expect(result, isTrue);
    });

    test('menolak teks kosong atau hanya berisi spasi/tab/baris baru', () {
      expect(isValidTaskTitle(''), isFalse);
      expect(isValidTaskTitle('   '), isFalse);
      expect(isValidTaskTitle('\t\n  '), isFalse);
    });
  });

  group('TaskTitleValidator.validate', () {
    const validator = TaskTitleValidator();

    test('mengembalikan null untuk judul tugas yang valid', () {
      final error = validator.validate('Kerjakan Laporan Minggu 12');
      expect(error, isNull);
    });

    test(
      'kasus tepi panjang karakter: menolak < 3 dan menerima tepat 3 karakter',
      () {
        expect(
          validator.validate('UI'),
          equals('Judul tugas minimal 3 karakter.'),
        );
        expect(validator.validate('UTS'), isNull);
        expect(validator.validate('  UTS  '), isNull);
      },
    );

    test(
      'kasus tepi batas atas: menerima 100 karakter dan menolak 101 karakter',
      () {
        final exact100 = 'a' * 100;
        final over101 = 'a' * 101;

        expect(validator.validate(exact100), isNull);
        expect(
          validator.validate(over101),
          equals('Judul tugas maksimal 100 karakter.'),
        );
      },
    );

    test(
      'menolak judul duplikat pada tugas aktif (case-insensitive & trim)',
      () {
        final existing = [
          CampusTask(
            id: '1',
            title: 'Belajar Unit Test',
            createdAt: DateTime(2026, 12, 5),
          ),
        ];

        final error = validator.validate(
          '  belajar unit test  ',
          existingTasks: existing,
        );

        expect(error, equals('Tugas aktif dengan judul yang sama sudah ada.'));
      },
    );

    test(
      'mengizinkan judul yang sama apabila tugas sebelumnya sudah selesai',
      () {
        final existing = [
          CampusTask(
            id: '1',
            title: 'Belajar Unit Test',
            createdAt: DateTime(2026, 12, 5),
            isCompleted: true,
          ),
        ];

        final error = validator.validate(
          'Belajar Unit Test',
          existingTasks: existing,
        );

        expect(error, isNull);
      },
    );
  });
}
