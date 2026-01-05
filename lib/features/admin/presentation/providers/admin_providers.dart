import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/user_service.dart';
import '../../data/repositories/user_repository_impl.dart';
import '../../domain/repositories/user_repository.dart';
import '../../domain/usecases/user_management_usecases.dart';

// Core service provider
final userServiceProvider = Provider<UserService>((ref) {
  return UserService();
});

// Repository provider
final userRepositoryProvider = Provider<UserRepository>((ref) {
  final userService = ref.watch(userServiceProvider);
  return UserRepositoryImpl(userService);
});

// Use case providers
final getUsersUseCaseProvider = Provider<GetUsersUseCase>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return GetUsersUseCase(repository);
});

final createUserUseCaseProvider = Provider<CreateUserUseCase>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return CreateUserUseCase(repository);
});

final updateUserUseCaseProvider = Provider<UpdateUserUseCase>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return UpdateUserUseCase(repository);
});

final deleteUserUseCaseProvider = Provider<DeleteUserUseCase>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return DeleteUserUseCase(repository);
});

final resetUserPasswordUseCaseProvider = Provider<ResetUserPasswordUseCase>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return ResetUserPasswordUseCase(repository);
});