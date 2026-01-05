import '../repositories/user_repository.dart';
import '../../../../shared/models/user.dart';

class GetUsersUseCase {
  final UserRepository _userRepository;

  GetUsersUseCase(this._userRepository);

  Future<List<User>> execute() async {
    return await _userRepository.getAllUsers();
  }
}

class CreateUserUseCase {
  final UserRepository _userRepository;

  CreateUserUseCase(this._userRepository);

  Future<User> execute({
    required String email,
    required String name,
    required UserRole role,
    String? managerId,
    String? password,
  }) async {
    return await _userRepository.createUser(
      email: email,
      name: name,
      role: role,
      managerId: managerId,
      password: password,
    );
  }
}

class UpdateUserUseCase {
  final UserRepository _userRepository;

  UpdateUserUseCase(this._userRepository);

  Future<void> execute(User user) async {
    return await _userRepository.updateUser(user);
  }
}

class DeleteUserUseCase {
  final UserRepository _userRepository;

  DeleteUserUseCase(this._userRepository);

  Future<void> execute(String userId) async {
    return await _userRepository.deleteUser(userId);
  }
}

class ResetUserPasswordUseCase {
  final UserRepository _userRepository;

  ResetUserPasswordUseCase(this._userRepository);

  Future<void> execute(String email) async {
    return await _userRepository.resetUserPassword(email);
  }
}