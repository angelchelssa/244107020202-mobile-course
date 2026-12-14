import 'package:campu_notify/features/tasks/domain/entities/campus_task.dart';
import 'package:campu_notify/features/tasks/domain/services/task_service.dart';
import 'package:campu_notify/features/tasks/domain/services/task_title_validator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_task_repository.dart';

void main() {
  group('TaskService.loadTasks', () {
    test('meneruskan daftar tugas dari repository saat sukses', () async {
      // Arrange
      final sample = CampusTask(
        id: 't1',
        title: 'Baca materi pengujian',
        createdAt: DateTime(2026, 12, 5),
      );
      final fakeRepo = FakeTaskRepository(initialTasks: [sample]);
      final service = TaskService(fakeRepo);

      // Act
      final result = await service.loadTasks();

      // Assert
      expect(result, [sample]);
      expect(fakeRepo.loadCalls, 1);
    });

    test('meneruskan exception saat repository gagal (tidak diam-diam jadi list kosong)', () async {
      // Arrange
      final fakeRepo = FakeTaskRepository(
        loadError: Exception('Koneksi penyimpanan terputus'),
      );
      final service = TaskService(fakeRepo);

      // Act & Assert
      await expectLater(service.loadTasks(), throwsException);
    });
  });

  group('TaskService.createTask', () {
    test(
      'merapikan spasi tepi judul sebelum meneruskan ke repository',
      () async {
        final fakeRepo = FakeTaskRepository();
        final service = TaskService(fakeRepo);

        final created = await service.createTask('   Susun Widget Test   ');

        expect(created.title, 'Susun Widget Test');
        expect(fakeRepo.addCalls, 1);
      },
    );

    test('melempar TaskValidationException dan tidak memanggil repository jika judul tidak valid', () async {
      final fakeRepo = FakeTaskRepository();
      final service = TaskService(fakeRepo);

      await expectLater(
        service.createTask('   '),
        throwsA(isA<TaskValidationException>()),
      );
      expect(fakeRepo.addCalls, 0);
    });

    test('meneruskan error apabila penyimpanan ke repository gagal', () async {
      final fakeRepo = FakeTaskRepository(addError: Exception('Disk penuh'));
      final service = TaskService(fakeRepo);

      await expectLater(service.createTask('Tugas Valid'), throwsException);
      expect(fakeRepo.addCalls, 1);
    });
  });

  group('TaskService.toggleTask & deleteTask', () {
    test(
      'mengubah status selesai dan menghapus tugas melalui repository',
      () async {
        final initial = CampusTask(
          id: 't1',
          title: 'Review PR Minggu 12',
          createdAt: DateTime(2026, 12, 5),
        );
        final fakeRepo = FakeTaskRepository(initialTasks: [initial]);
        final service = TaskService(fakeRepo);

        final toggled = await service.toggleTask('t1');
        expect(toggled.isCompleted, isTrue);

        await service.deleteTask('t1');
        expect(await service.loadTasks(), isEmpty);
      },
    );
  });
}
