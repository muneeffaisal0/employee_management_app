import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/task_repository_impl.dart';
import '../../domain/repositories/task_repository.dart';
import '../../domain/usecases/task_management_usecases.dart';
import '../../../../core/providers/firebase_provider.dart';
import 'task_provider.dart';

// Repository Provider
final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return TaskRepositoryImpl(firebaseService);
});

// Use Case Providers
final createTaskUseCaseProvider = Provider<CreateTaskUseCase>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return CreateTaskUseCase(repository);
});

final getTasksUseCaseProvider = Provider<GetTasksUseCase>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return GetTasksUseCase(repository);
});

final updateTaskStatusUseCaseProvider = Provider<UpdateTaskStatusUseCase>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return UpdateTaskStatusUseCase(repository);
});

final getOverdueTasksUseCaseProvider = Provider<GetOverdueTasksUseCase>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return GetOverdueTasksUseCase(repository);
});

final getTasksDueSoonUseCaseProvider = Provider<GetTasksDueSoonUseCase>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return GetTasksDueSoonUseCase(repository);
});

final addTaskCommentUseCaseProvider = Provider<AddTaskCommentUseCase>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return AddTaskCommentUseCase(repository);
});

final getTaskCommentsUseCaseProvider = Provider<GetTaskCommentsUseCase>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return GetTaskCommentsUseCase(repository);
});

// Task Provider (State Notifier)
final taskProvider = StateNotifierProvider<TaskNotifier, TaskState>((ref) {
  final createTaskUseCase = ref.watch(createTaskUseCaseProvider);
  final getTasksUseCase = ref.watch(getTasksUseCaseProvider);
  final updateTaskStatusUseCase = ref.watch(updateTaskStatusUseCaseProvider);
  final getOverdueTasksUseCase = ref.watch(getOverdueTasksUseCaseProvider);
  final getTasksDueSoonUseCase = ref.watch(getTasksDueSoonUseCaseProvider);
  final addTaskCommentUseCase = ref.watch(addTaskCommentUseCaseProvider);
  final getTaskCommentsUseCase = ref.watch(getTaskCommentsUseCaseProvider);

  return TaskNotifier(
    createTaskUseCase,
    getTasksUseCase,
    updateTaskStatusUseCase,
    getOverdueTasksUseCase,
    getTasksDueSoonUseCase,
    addTaskCommentUseCase,
    getTaskCommentsUseCase,
  );
});