import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/task.dart';
import '../../domain/usecases/task_management_usecases.dart';
import '../../../../core/services/firebase_service.dart';

class TaskState {
  final List<Task> tasks;
  final bool isLoading;
  final String? error;

  const TaskState({
    this.tasks = const [],
    this.isLoading = false,
    this.error,
  });

  TaskState copyWith({
    List<Task>? tasks,
    bool? isLoading,
    String? error,
  }) {
    return TaskState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class TaskNotifier extends StateNotifier<TaskState> {
  final CreateTaskUseCase _createTaskUseCase;
  final GetTasksUseCase _getTasksUseCase;
  final UpdateTaskStatusUseCase _updateTaskStatusUseCase;
  final GetOverdueTasksUseCase _getOverdueTasksUseCase;
  final GetTasksDueSoonUseCase _getTasksDueSoonUseCase;
  final AddTaskCommentUseCase _addTaskCommentUseCase;
  final GetTaskCommentsUseCase _getTaskCommentsUseCase;

  TaskNotifier(
    this._createTaskUseCase,
    this._getTasksUseCase,
    this._updateTaskStatusUseCase,
    this._getOverdueTasksUseCase,
    this._getTasksDueSoonUseCase,
    this._addTaskCommentUseCase,
    this._getTaskCommentsUseCase,
  ) : super(const TaskState()) {
    loadTasks();
  }

  Future<void> loadTasks({String? userId, bool assignedTo = true}) async {
    if (userId == null) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      final tasks = await _getTasksUseCase.execute(userId, assignedTo: assignedTo);
      state = state.copyWith(tasks: tasks, isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }


  Future<List<Task>>getTasksAssignedBy({String? userId, bool assignedTo = false}) async {
    if (userId == null) return[];

    try {
      return await _getTasksUseCase.execute(userId, assignedTo: false);
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return [];
    }
  }
  Future<void> createTask({
    required String title,
    required String description,
    required String assignedById,
    required String assignedByName,
    required String assignedToId,
    required String assignedToName,
    required TaskPriority priority,
    DateTime? dueDate,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final task = await _createTaskUseCase.execute(
        title: title,
        description: description,
        assignedById: assignedById,
        assignedByName: assignedByName,
        assignedToId: assignedToId,
        assignedToName: assignedToName,
        priority: priority,
        dueDate: dueDate,
      );

      // Add to local state
      final updatedTasks = [task, ...state.tasks];
      state = state.copyWith(tasks: updatedTasks, isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> updateTaskStatus(String taskId, TaskStatus status) async {
    try {
      final updatedTask = await _updateTaskStatusUseCase.execute(taskId, status);

      // Update local state
      final updatedTasks = state.tasks.map((task) {
        return task.id == taskId ? updatedTask : task;
      }).toList();

      state = state.copyWith(tasks: updatedTasks);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<List<Task>> getOverdueTasks(String userId) async {
    try {
      return await _getOverdueTasksUseCase.execute(userId);
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return [];
    }
  }

  Future<List<Task>> getTasksDueSoon({int days = 7}) async {
    try {
      return await _getTasksDueSoonUseCase.execute(days: days);
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return [];
    }
  }

  Future<void> addComment(String taskId, TaskComment comment) async {
    try {
      await _addTaskCommentUseCase.execute(taskId, comment);

      // Update local state
      final updatedTasks = state.tasks.map((task) {
        if (task.id == taskId) {
          final updatedComments = [...task.comments, comment];
          return task.copyWith(comments: updatedComments);
        }
        return task;
      }).toList();

      state = state.copyWith(tasks: updatedTasks);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<List<TaskComment>> getTaskComments(String taskId) async {
    try {
      return await _getTaskCommentsUseCase.execute(taskId);
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return [];
    }
  }

  // Helper methods
  List<Task> getTasksByStatus(TaskStatus status) {
    return state.tasks.where((task) => task.status == status).toList();
  }

  List<Task> getTasksByPriority(TaskPriority priority) {
    return state.tasks.where((task) => task.priority == priority).toList();
  }

  Task? getTaskById(String taskId) {
    return state.tasks.firstWhere(
      (task) => task.id == taskId,
      orElse: () => null as Task,
    );
  }
}