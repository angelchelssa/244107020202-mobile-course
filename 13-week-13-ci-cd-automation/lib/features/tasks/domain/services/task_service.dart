import '../entities/campus_task.dart';
import '../repositories/task_repository.dart';
import 'task_title_validator.dart';

/// Service domain yang menyatukan validasi aturan bisnis dan kontrak repository.
class TaskService {
  const TaskService(
    this._repository, {
    this.validator = const TaskTitleValidator(),
  });

  final TaskRepository _repository;
  final TaskTitleValidator validator;

  Future<List<CampusTask>> loadTasks() {
    return _repository.getTasks();
  }

  Future<CampusTask> createTask(
    String rawTitle, {
    List<CampusTask> currentTasks = const [],
  }) async {
    final validationError = validator.validate(
      rawTitle,
      existingTasks: currentTasks,
    );
    if (validationError != null) {
      throw TaskValidationException(validationError);
    }

    final cleanTitle = validator.normalize(rawTitle);
    return _repository.addTask(cleanTitle);
  }

  Future<CampusTask> toggleTask(String id) {
    return _repository.toggleTask(id);
  }

  Future<void> deleteTask(String id) {
    return _repository.deleteTask(id);
  }
}
