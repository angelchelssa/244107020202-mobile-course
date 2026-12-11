import 'dart:async';

import 'package:campu_notify/features/tasks/domain/entities/campus_task.dart';
import 'package:campu_notify/features/tasks/presentation/pages/task_list_page.dart';
import 'package:campu_notify/features/tasks/presentation/providers/task_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_task_repository.dart';

Widget _buildTestableTaskPage(FakeTaskRepository fakeRepo) {
  return ProviderScope(
    overrides: [taskRepositoryProvider.overrideWithValue(fakeRepo)],
    child: const MaterialApp(home: TaskListPage()),
  );
}

void main() {
  group('TaskListPage Widget Tests', () {
    testWidgets(
      'menampilkan judul halaman dan empty state saat daftar kosong',
      (tester) async {
        final fakeRepo = FakeTaskRepository();

        await tester.pumpWidget(_buildTestableTaskPage(fakeRepo));
        await tester.pumpAndSettle();

        expect(find.text('Daftar Tugas Kampus'), findsOneWidget);
        expect(find.byKey(const Key('tasks-empty-state')), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan indikator loading saat data sedang dimuat tanpa Future.delayed',
      (tester) async {
        final completer = Completer<void>();
        final fakeRepo = FakeTaskRepository(
          pendingLoadCompleter: completer,
          initialTasks: [
            CampusTask(
              id: 't1',
              title: 'Baca modul pengujian',
              createdAt: DateTime(2026, 12, 5),
            ),
          ],
        );

        await tester.pumpWidget(_buildTestableTaskPage(fakeRepo));
        await tester.pump();

        expect(
          find.byKey(const Key('tasks-loading-indicator')),
          findsOneWidget,
        );

        completer.complete();
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('tasks-loading-indicator')), findsNothing);
        expect(find.text('Baca modul pengujian'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan pesan validasi saat input kosong atau terlalu pendek',
      (tester) async {
        final fakeRepo = FakeTaskRepository();

        await tester.pumpWidget(_buildTestableTaskPage(fakeRepo));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('save-task-button')));
        await tester.pumpAndSettle();

        expect(find.text('Judul tugas tidak boleh kosong.'), findsOneWidget);
        expect(fakeRepo.addCalls, 0);

        await tester.enterText(find.byKey(const Key('task-title-field')), 'AB');
        await tester.tap(find.byKey(const Key('save-task-button')));
        await tester.pumpAndSettle();

        expect(find.text('Judul tugas minimal 3 karakter.'), findsOneWidget);
        expect(fakeRepo.addCalls, 0);
      },
    );

    testWidgets(
      'menambahkan tugas valid, mengosongkan input, serta dapat menandai selesai dan menghapus',
      (tester) async {
        final fakeRepo = FakeTaskRepository();

        await tester.pumpWidget(_buildTestableTaskPage(fakeRepo));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('task-title-field')),
          'Baca materi pengujian',
        );
        await tester.tap(find.byKey(const Key('save-task-button')));
        await tester.pumpAndSettle();

        expect(find.text('Baca materi pengujian'), findsOneWidget);
        expect(find.byKey(const Key('tasks-empty-state')), findsNothing);

        final textField = tester.widget<TextField>(
          find.byKey(const Key('task-title-field')),
        );
        expect(textField.controller?.text, isEmpty);

        // Tandai selesai
        await tester.tap(find.byKey(const Key('toggle-task-fake-101')));
        await tester.pumpAndSettle();

        final checkbox = tester.widget<Checkbox>(
          find.byKey(const Key('toggle-task-fake-101')),
        );
        expect(checkbox.value, isTrue);

        // Hapus tugas
        await tester.tap(find.byKey(const Key('delete-task-fake-101')));
        await tester.pumpAndSettle();

        expect(find.text('Baca materi pengujian'), findsNothing);
        expect(find.byKey(const Key('tasks-empty-state')), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan banner error saat repository gagal dan pulih setelah klik Coba Lagi',
      (tester) async {
        final fakeRepo = FakeTaskRepository(
          loadError: Exception('Server gagal merespons'),
          initialTasks: [
            CampusTask(
              id: 't1',
              title: 'Tugas Setelah Pulih',
              createdAt: DateTime(2026, 12, 5),
            ),
          ],
        );

        await tester.pumpWidget(_buildTestableTaskPage(fakeRepo));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('task-error-banner')), findsOneWidget);
        expect(
          find.text('Gagal memuat daftar tugas. Silakan coba lagi.'),
          findsOneWidget,
        );

        // Pulihkan repository lalu tekan Coba Lagi
        fakeRepo.loadError = null;
        await tester.tap(find.byKey(const Key('retry-load-tasks-button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('task-error-banner')), findsNothing);
        expect(find.text('Tugas Setelah Pulih'), findsOneWidget);
      },
    );
  });
}
