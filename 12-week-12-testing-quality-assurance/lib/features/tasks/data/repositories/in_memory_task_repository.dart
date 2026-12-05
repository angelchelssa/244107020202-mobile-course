import '../../domain/entities/campus_task.dart';
import '../../domain/repositories/task_repository.dart';

/// Implementasi in-memory default saat aplikasi dijalankan di perangkat/emulator.
class InMemoryTaskRepository implements TaskRepository {
  InMemoryTaskRepository({
    List<CampusTask>? initialTasks,
    this.latency = const Duration(milliseconds: 120),
    DateTime Function()? now,
  })  : _tasks = List<CampusTask>.from(initialTasks ?? const []),
        _now = now ?? DateTime.now;

  final List<CampusTask> _tasks;
  final Duration latency;
  final DateTime Function() _now;
  int _counter = 0;

  @override
  Future<List<CampusTask>> getTasks() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return List<CampusTask>.unmodifiable(_tasks);
  }

  @override
  Future<CampusTask> addTask(String title) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    _counter++;
    final created = CampusTask(
      id: 'task-$_counter',
      title: title,
      createdAt: _now(),
    );
    _tasks.add(created);
    return created;
  }

  @override
  Future<CampusTask> toggleTask(String id) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) {
      throw StateError('Tugas dengan ID $id tidak ditemukan.');
    }
    final updated = _tasks[idx].copyWith(isCompleted: !_tasks[idx].isCompleted);
    _tasks[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteTask(String id) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    _tasks.removeWhere((t) => t.id == id);
  }
}
