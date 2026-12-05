import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/campus_task.dart';
import '../providers/task_providers.dart';

class TaskListPage extends ConsumerStatefulWidget {
  const TaskListPage({super.key});

  @override
  ConsumerState<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends ConsumerState<TaskListPage> {
  final _titleController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(taskListProvider.notifier).loadTasks();
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _submitTask() async {
    final ok = await ref
        .read(taskListProvider.notifier)
        .addTask(_titleController.text);
    if (ok && mounted) {
      _titleController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(taskListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Tugas Kampus'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('task-title-field'),
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: 'Judul tugas kuliah',
                      hintText: 'Contoh: Laporan Praktikum Minggu 12',
                      border: const OutlineInputBorder(),
                      errorText: state.validationError,
                    ),
                    onSubmitted: (_) => _submitTask(),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  key: const Key('save-task-button'),
                  onPressed: state.isSubmitting ? null : _submitTask,
                  icon: const Icon(Icons.add),
                  label: const Text('Simpan'),
                ),
              ],
            ),
          ),
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: MaterialBanner(
                key: const Key('task-error-banner'),
                content: Text(state.errorMessage!),
                leading: const Icon(Icons.error_outline, color: Colors.red),
                actions: [
                  TextButton(
                    key: const Key('retry-load-tasks-button'),
                    onPressed: () =>
                        ref.read(taskListProvider.notifier).loadTasks(),
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _buildBody(state),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(TaskListState state) {
    if (state.isLoading && state.tasks.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          key: Key('tasks-loading-indicator'),
        ),
      );
    }

    if (state.tasks.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada tugas kampus. Tambahkan tugas pertama Anda!',
          key: Key('tasks-empty-state'),
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView.builder(
      itemCount: state.tasks.length,
      itemBuilder: (context, index) {
        final task = state.tasks[index];
        return _TaskItemTile(
          key: ValueKey(task.id),
          task: task,
          onToggle: () =>
              ref.read(taskListProvider.notifier).toggleTask(task.id),
          onDelete: () =>
              ref.read(taskListProvider.notifier).deleteTask(task.id),
        );
      },
    );
  }
}

class _TaskItemTile extends StatelessWidget {
  const _TaskItemTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onDelete,
  });

  final CampusTask task;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Checkbox(
        key: Key('toggle-task-${task.id}'),
        value: task.isCompleted,
        onChanged: (_) => onToggle(),
      ),
      title: Text(
        task.title,
        style: TextStyle(
          decoration: task.isCompleted ? TextDecoration.lineThrough : null,
        ),
      ),
      trailing: IconButton(
        key: Key('delete-task-${task.id}'),
        icon: const Icon(Icons.delete_outline),
        tooltip: 'Hapus tugas',
        onPressed: onDelete,
      ),
    );
  }
}
