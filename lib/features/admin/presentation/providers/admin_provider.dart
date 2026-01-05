import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/usecases/user_management_usecases.dart';
import '../../../../shared/models/user.dart';
import 'admin_providers.dart';

class AdminState {
  final List<User> users;
  final bool isLoading;
  final String? error;

  const AdminState({
    this.users = const [],
    this.isLoading = false,
    this.error,
  });

  AdminState copyWith({
    List<User>? users,
    bool? isLoading,
    String? error,
  }) {
    return AdminState(
      users: users ?? this.users,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class AdminNotifier extends StateNotifier<AdminState> {
  final GetUsersUseCase _getUsersUseCase;
  final CreateUserUseCase _createUserUseCase;
  final UpdateUserUseCase _updateUserUseCase;
  final DeleteUserUseCase _deleteUserUseCase;
  final ResetUserPasswordUseCase _resetUserPasswordUseCase;

  AdminNotifier(
    this._getUsersUseCase,
    this._createUserUseCase,
    this._updateUserUseCase,
    this._deleteUserUseCase,
    this._resetUserPasswordUseCase,
  ) : super(const AdminState());

  Future<void> loadUsers() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final users = await _getUsersUseCase.execute();
      state = state.copyWith(users: users, isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> createUser({
    required String email,
    required String name,
    required UserRole role,
    String? managerId,
    String? password,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _createUserUseCase.execute(
        email: email,
        name: name,
        role: role,
        managerId: managerId,
        password: password,
      );
      // Reload users after creation
      await loadUsers();
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> updateUser(User user) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _updateUserUseCase.execute(user);
      // Reload users after update
      await loadUsers();
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> deleteUser(String userId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _deleteUserUseCase.execute(userId);
      // Reload users after deletion
      await loadUsers();
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> resetUserPassword(String email) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _resetUserPasswordUseCase.execute(email);
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }
}

final adminProvider = StateNotifierProvider<AdminNotifier, AdminState>((ref) {
  final getUsersUseCase = ref.watch(getUsersUseCaseProvider);
  final createUserUseCase = ref.watch(createUserUseCaseProvider);
  final updateUserUseCase = ref.watch(updateUserUseCaseProvider);
  final deleteUserUseCase = ref.watch(deleteUserUseCaseProvider);
  final resetUserPasswordUseCase = ref.watch(resetUserPasswordUseCaseProvider);

  return AdminNotifier(
    getUsersUseCase,
    createUserUseCase,
    updateUserUseCase,
    deleteUserUseCase,
    resetUserPasswordUseCase,
  );
});