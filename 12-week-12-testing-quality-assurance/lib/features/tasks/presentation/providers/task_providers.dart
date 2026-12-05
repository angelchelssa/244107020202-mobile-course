import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/in_memory_task_repository.dart';
import '../../domain/entities/campus_task.dart';
import '../../domain/repositories/task_repository.dart';
import '../../domain/services/task_service.dart';
import '../../domain/services/task_title_validator.dart';

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => InMemoryTaskRepository(),
);

final taskServiceProvider = Provider<TaskService>(
  (ref) => TaskService(ref.watch(taskRepositoryProvider)),
);

class TaskListState {
  const TaskListState({
    this.tasks = const [],
    this.isLoading = false,
    this.isSubmitting = false,
    this.validationError,
    this.errorMessage,
  });

  final List<CampusTask> tasks;
  final bool isLoading;
  final bool isSubmitting;
  final String? validationError;
  final String? errorMessage;

  TaskListState copyWith({
    List<CampusTask>? tasks,
    bool? isLoading,
    bool? isSubmitting,
    String? validationError,
    bool clearValidationError = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return TaskListState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      validationError: clearValidationError
          ? null
          : (validationError ?? this.validationError),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class TaskListNotifier extends Notifier<TaskListState> {
  @override
  TaskListState build() => const TaskListState();

  TaskService get _service => ref.read(taskServiceProvider);

  Future<void> loadTasks() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, clearErrorMessage: true);
    try {
      final loaded = await _service.loadTasks();
      state = state.copyWith(
        tasks: loaded,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat daftar tugas. Silakan coba lagi.',
      );
    }
  }

  /// Mengembalikan `true` jika tugas berhasil ditambahkan, `false` jika gagal.
  Future<bool> addTask(String rawTitle) async {
    if (state.isSubmitting) return false;
    state = state.copyWith(
      isSubmitting: true,
      clearValidationError: true,
      clearErrorMessage: true,
    );
    try {
      final created = await _service.createTask(
        rawTitle,
        currentTasks: state.tasks,
      );
      state = state.copyWith(
        tasks: [...state.tasks, created],
        isSubmitting: false,
      );
      return true;
    } on TaskValidationException catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        validationError: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Gagal menyimpan tugas baru. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<void> toggleTask(String id) async {
    state = state.copyWith(clearErrorMessage: true);
    try {
      final updated = await _service.toggleTask(id);
      state = state.copyWith(
        tasks: [
          for (final t in state.tasks)
            if (t.id == id) updated else t,
        ],
      );
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'Gagal memperbarui status tugas.',
      );
    }
  }

  Future<void> deleteTask(String id) async {
    state = state.copyWith(clearErrorMessage: true);
    try {
      await _service.deleteTask(id);
      state = state.copyWith(
        tasks: state.tasks.where((t) => t.id != id).toList(),
      );
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'Gagal menghapus tugas.',
      );
    }
  }
}

final taskListProvider = NotifierProvider<TaskListNotifier, TaskListState>(
  TaskListNotifier.new,
);
