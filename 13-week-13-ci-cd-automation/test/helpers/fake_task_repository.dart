import 'dart:async';

import 'package:campu_notify/features/tasks/domain/entities/campus_task.dart';
import 'package:campu_notify/features/tasks/domain/repositories/task_repository.dart';

/// Fake repository yang dikendalikan penuh oleh pengujian (tanpa jaringan/timer nyata).
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({
    List<CampusTask> initialTasks = const [],
    this.loadError,
    this.addError,
    this.toggleError,
    this.deleteError,
    this.pendingLoadCompleter,
  }) : _tasks = List<CampusTask>.from(initialTasks);

  final List<CampusTask> _tasks;

  Exception? loadError;
  Exception? addError;
  Exception? toggleError;
  Exception? deleteError;

  /// Opsional: menahan penyelesaian [getTasks] agar pengujian widget dapat
  /// memeriksa indikator loading secara deterministik tanpa Future.delayed.
  Completer<void>? pendingLoadCompleter;

  int loadCalls = 0;
  int addCalls = 0;
  int toggleCalls = 0;
  int deleteCalls = 0;
  int _counter = 100;

  @override
  Future<List<CampusTask>> getTasks() async {
    loadCalls++;
    if (pendingLoadCompleter != null) {
      await pendingLoadCompleter!.future;
    }
    if (loadError != null) {
      throw loadError!;
    }
    return List<CampusTask>.unmodifiable(_tasks);
  }

  @override
  Future<CampusTask> addTask(String title) async {
    addCalls++;
    if (addError != null) {
      throw addError!;
    }
    _counter++;
    final created = CampusTask(
      id: 'fake-$_counter',
      title: title,
      createdAt: DateTime(2026, 12, 5, 10),
    );
    _tasks.add(created);
    return created;
  }

  @override
  Future<CampusTask> toggleTask(String id) async {
    toggleCalls++;
    if (toggleError != null) {
      throw toggleError!;
    }
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index == -1) {
      throw Exception('Tugas tidak ditemukan: $id');
    }
    final updated = _tasks[index].copyWith(
      isCompleted: !_tasks[index].isCompleted,
    );
    _tasks[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteTask(String id) async {
    deleteCalls++;
    if (deleteError != null) {
      throw deleteError!;
    }
    _tasks.removeWhere((t) => t.id == id);
  }
}
