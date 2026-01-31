import '../entities/task.dart';

abstract class TaskRepository {
  // Task CRUD operations
  Future<Task> createTask(Task task);
  Future<Task?> getTask(String taskId);
  Future<List<Task>> getTasksAssignedTo(String userId);
  Future<List<Task>> getTasksAssignedBy(String userId);
  Future<List<Task>> getAllTasks();
  Future<Task> updateTask(String taskId, Task task);
  Future<void> deleteTask(String taskId);

  // Task status operations
  Future<Task> updateTaskStatus(String taskId, TaskStatus status);
  Future<List<Task>> getTasksByStatus(TaskStatus status);

  // Task filtering and search
  Future<List<Task>> getTasksByPriority(TaskPriority priority);
  Future<List<Task>> getOverdueTasks(String userId);
  Future<List<Task>> getTasksDueSoon({int days = 7});
  Future<List<Task>> searchTasks(String query);

  // Comments
  Future<TaskComment> addComment(String taskId, TaskComment comment);
  Future<List<TaskComment>> getTaskComments(String taskId);

  // Stream operations for real-time updates
  Stream<List<Task>> getTasksStream(String userId);
  Stream<Task> getTaskStream(String taskId);
}