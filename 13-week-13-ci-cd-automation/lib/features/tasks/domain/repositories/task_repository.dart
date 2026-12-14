import '../entities/campus_task.dart';

/// Kontrak abstrak sumber data tugas agar logika bisnis & UI
/// dapat diuji secara terisolasi menggunakan FakeTaskRepository.
abstract interface class TaskRepository {
  Future<List<CampusTask>> getTasks();

  Future<CampusTask> addTask(String title);

  Future<CampusTask> toggleTask(String id);

  Future<void> deleteTask(String id);
}
