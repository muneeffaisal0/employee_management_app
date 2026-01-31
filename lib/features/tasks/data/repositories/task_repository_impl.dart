import 'package:uuid/uuid.dart';
import '../../domain/entities/task.dart';
import '../../domain/repositories/task_repository.dart';
import '../../../../core/services/firebase_service.dart';

class TaskRepositoryImpl implements TaskRepository {
  final FirebaseService _firebaseService;
  final Uuid _uuid = const Uuid();

  TaskRepositoryImpl(this._firebaseService);

  @override
  Future<Task> createTask(Task task) async {
    if (!_firebaseService.isInitialized) {
      throw Exception('Firebase not available');
    }

    try {
      final taskData = task.toJson();
      await _firebaseService.setDocument('tasks', task.id, taskData);
      print('Task created successfully: ${task.title}');
      return task;
    } catch (e) {
      print('Error creating task: $e');
      rethrow;
    }
  }

  @override
  Future<Task?> getTask(String taskId) async {
    if (!_firebaseService.isInitialized) {
      return null;
    }

    try {
      final doc = await _firebaseService.getDocument('tasks', taskId);
      if (doc.exists && doc.data() != null) {
        return Task.fromJson(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error getting task: $e');
      return null;
    }
  }

  @override
  Future<List<Task>> getTasksAssignedTo(String userId) async {
    if (!_firebaseService.isInitialized) {
      return [];
    }

    try {
      final query = _firebaseService.tasks.where('assignedToId', isEqualTo: userId);
      final snapshot = await _firebaseService.getCollection('tasks', query: query);

      return snapshot.docs
          .map((doc) => Task.fromJson(doc.data()))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      print('Error getting tasks assigned to user: $e');
      return [];
    }
  }

  @override
  Future<List<Task>> getTasksAssignedBy(String userId) async {
    if (!_firebaseService.isInitialized) {
      return [];
    }

    try {
      final query = _firebaseService.tasks.where('assignedById', isEqualTo: userId);
      final snapshot = await _firebaseService.getCollection('tasks', query: query);

      return snapshot.docs
          .map((doc) => Task.fromJson(doc.data()))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      print('Error getting tasks assigned by user: $e');
      return [];
    }
  }

  @override
  Future<List<Task>> getAllTasks() async {
    if (!_firebaseService.isInitialized) {
      return [];
    }

    try {
      final snapshot = await _firebaseService.getCollection('tasks');
      return snapshot.docs
          .map((doc) => Task.fromJson(doc.data()))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      print('Error getting all tasks: $e');
      return [];
    }
  }

  @override
  Future<Task> updateTask(String taskId, Task task) async {
    if (!_firebaseService.isInitialized) {
      throw Exception('Firebase not available');
    }

    try {
      final taskData = task.toJson();
      await _firebaseService.updateDocument('tasks', taskId, taskData);
      print('Task updated successfully: ${task.title}');
      return task;
    } catch (e) {
      print('Error updating task: $e');
      rethrow;
    }
  }

  @override
  Future<void> deleteTask(String taskId) async {
    if (!_firebaseService.isInitialized) {
      return;
    }

    try {
      await _firebaseService.deleteDocument('tasks', taskId);
      print('Task deleted successfully: $taskId');
    } catch (e) {
      print('Error deleting task: $e');
      rethrow;
    }
  }

  @override
  Future<Task> updateTaskStatus(String taskId, TaskStatus status) async {
    if (!_firebaseService.isInitialized) {
      throw Exception('Firebase not available');
    }

    try {
      final task = await getTask(taskId);
      if (task == null) {
        throw Exception('Task not found');
      }

      final updatedTask = task.copyWith(
        status: status,
        completedAt: status == TaskStatus.completed ? DateTime.now() : null,
      );

      return await updateTask(taskId, updatedTask);
    } catch (e) {
      print('Error updating task status: $e');
      rethrow;
    }
  }

  @override
  Future<List<Task>> getTasksByStatus(TaskStatus status) async {
    if (!_firebaseService.isInitialized) {
      return [];
    }

    try {
      final query = _firebaseService.tasks.where('status', isEqualTo: status.name);
      final snapshot = await _firebaseService.getCollection('tasks', query: query);

      return snapshot.docs
          .map((doc) => Task.fromJson(doc.data()))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      print('Error getting tasks by status: $e');
      return [];
    }
  }

  @override
  Future<List<Task>> getTasksByPriority(TaskPriority priority) async {
    if (!_firebaseService.isInitialized) {
      return [];
    }

    try {
      final query = _firebaseService.tasks.where('priority', isEqualTo: priority.name);
      final snapshot = await _firebaseService.getCollection('tasks', query: query);

      return snapshot.docs
          .map((doc) => Task.fromJson(doc.data()))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      print('Error getting tasks by priority: $e');
      return [];
    }
  }

  @override
  Future<List<Task>> getOverdueTasks(String userId) async {
    if (!_firebaseService.isInitialized) {
      return [];
    }

    try {
      final now = DateTime.now();
      final allTasks = await getAllTasks();

      return allTasks.where((task) =>
        task.dueDate != null &&
        task.dueDate!.isBefore(now) &&
        task.status != TaskStatus.completed &&
        task.status != TaskStatus.cancelled &&
        task.assignedToId == userId
      ).toList();
    } catch (e) {
      print('Error getting overdue tasks: $e');
      return [];
    }
  }

  @override
  Future<List<Task>> getTasksDueSoon({int days = 7}) async {
    if (!_firebaseService.isInitialized) {
      return [];
    }

    try {
      final now = DateTime.now();
      final futureDate = now.add(Duration(days: days));
      final allTasks = await getAllTasks();

      return allTasks.where((task) =>
        task.dueDate != null &&
        task.dueDate!.isAfter(now) &&
        task.dueDate!.isBefore(futureDate) &&
        task.status != TaskStatus.completed &&
        task.status != TaskStatus.cancelled
      ).toList();
    } catch (e) {
      print('Error getting tasks due soon: $e');
      return [];
    }
  }

  @override
  Future<List<Task>> searchTasks(String query) async {
    if (!_firebaseService.isInitialized) {
      return [];
    }

    try {
      final allTasks = await getAllTasks();
      final lowerQuery = query.toLowerCase();

      return allTasks.where((task) =>
        task.title.toLowerCase().contains(lowerQuery) ||
        task.description.toLowerCase().contains(lowerQuery) ||
        task.assignedToName.toLowerCase().contains(lowerQuery)
      ).toList();
    } catch (e) {
      print('Error searching tasks: $e');
      return [];
    }
  }

  @override
  Future<TaskComment> addComment(String taskId, TaskComment comment) async {
    if (!_firebaseService.isInitialized) {
      throw Exception('Firebase not available');
    }

    try {
      final task = await getTask(taskId);
      if (task == null) {
        throw Exception('Task not found');
      }

      final updatedComments = [...task.comments, comment];
      final updatedTask = task.copyWith(comments: updatedComments);

      await updateTask(taskId, updatedTask);
      print('Comment added to task: $taskId');
      return comment;
    } catch (e) {
      print('Error adding comment: $e');
      rethrow;
    }
  }

  @override
  Future<List<TaskComment>> getTaskComments(String taskId) async {
    try {
      final task = await getTask(taskId);
      return task?.comments ?? [];
    } catch (e) {
      print('Error getting task comments: $e');
      return [];
    }
  }

  @override
  Stream<List<Task>> getTasksStream(String userId) {
    if (!_firebaseService.isInitialized) {
      return Stream.value([]);
    }

    return _firebaseService.getCollectionStream('tasks').map(
      (snapshot) => snapshot.docs
          .map((doc) => Task.fromJson(doc.data()))
          .where((task) => task.assignedToId == userId || task.assignedById == userId)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }

  @override
  Stream<Task> getTaskStream(String taskId) {
    if (!_firebaseService.isInitialized) {
      return Stream.empty();
    }

    return _firebaseService.getDocumentStream('tasks', taskId).map(
      (doc) => Task.fromJson(doc.data()!),
    );
  }
}