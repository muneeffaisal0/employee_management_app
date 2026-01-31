import '../entities/task.dart';
import '../repositories/task_repository.dart';

class CreateTaskUseCase {
  final TaskRepository _repository;

  CreateTaskUseCase(this._repository);

  Future<Task> execute({
    required String title,
    required String description,
    required String assignedById,
    required String assignedByName,
    required String assignedToId,
    required String assignedToName,
    required TaskPriority priority,
    DateTime? dueDate,
    List<String> attachments = const [],
    Map<String, dynamic> metadata = const {},
  }) async {
    final task = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(), // Simple ID generation
      title: title,
      description: description,
      assignedById: assignedById,
      assignedByName: assignedByName,
      assignedToId: assignedToId,
      assignedToName: assignedToName,
      status: TaskStatus.pending,
      priority: priority,
      createdAt: DateTime.now(),
      dueDate: dueDate,
      attachments: attachments,
      metadata: metadata,
    );

    return await _repository.createTask(task);
  }
}

class GetTasksUseCase {
  final TaskRepository _repository;

  GetTasksUseCase(this._repository);

  Future<List<Task>> execute(String userId, {bool assignedTo = true}) async {
    if (assignedTo) {
      return await _repository.getTasksAssignedTo(userId);
    } else {
      return await _repository.getTasksAssignedBy(userId);
    }
  }
}

class UpdateTaskStatusUseCase {
  final TaskRepository _repository;

  UpdateTaskStatusUseCase(this._repository);

  Future<Task> execute(String taskId, TaskStatus status) async {
    return await _repository.updateTaskStatus(taskId, status);
  }
}

class GetOverdueTasksUseCase {
  final TaskRepository _repository;

  GetOverdueTasksUseCase(this._repository);

  Future<List<Task>> execute(String userId) async {
    return await _repository.getOverdueTasks(userId);
  }
}

class GetTasksDueSoonUseCase {
  final TaskRepository _repository;

  GetTasksDueSoonUseCase(this._repository);

  Future<List<Task>> execute({int days = 7}) async {
    return await _repository.getTasksDueSoon(days: days);
  }
}

class AddTaskCommentUseCase {
  final TaskRepository _repository;

  AddTaskCommentUseCase(this._repository);

  Future<TaskComment> execute(String taskId, TaskComment comment) async {
    return await _repository.addComment(taskId, comment);
  }
}

class GetTaskCommentsUseCase {
  final TaskRepository _repository;

  GetTaskCommentsUseCase(this._repository);

  Future<List<TaskComment>> execute(String taskId) async {
    return await _repository.getTaskComments(taskId);
  }
}