import 'package:uuid/uuid.dart';
import '../../../../shared/models/user.dart';
import '../../../../core/services/user_service.dart';
import '../../domain/repositories/user_repository.dart';

class UserRepositoryImpl implements UserRepository {
  final UserService _userService;
  final Uuid _uuid = const Uuid();

  UserRepositoryImpl(this._userService);

  @override
  Future<List<User>> getAllUsers() async {
    return await _userService.getAllUsers();
  }

  @override
  Future<User> createUser({
    required String email,
    required String name,
    required UserRole role,
    String? managerId,
    String? password,
  }) async {
    // Validate hierarchy requirements
    await _validateHierarchy(role, managerId);

    User ? manager;
    int usersCount = await _userService.getCollectionCount('users');
    print('Total users: $usersCount');

    if (role == UserRole.seniorManager) {
      managerId = (usersCount+1).toString(); // Assign self as manager
    }else{
      manager = await _userService.getUser(managerId!);
    }

    final user = User(
      id: '', // Will be set by Firebase Auth
      email: email,
      name: name,
      role: role,
      managerId: managerId,
      managerName: manager?.name,
      createdAt: DateTime.now(),
      isActive: true,
    );

    final createdUser = await _userService.createUser(user, password: password, isAdminCreation: true);
    return createdUser;
  }

  @override
  Future<void> updateUser(User user) async {
    // Validate hierarchy requirements when updating role or manager
    await _validateHierarchy(user.role, user.managerId);

    User ? manager = await _userService.getUser(user.managerId!);

    final updates = {
      'name': user.name,
      'role': user.role.name,
      'managerId': user.managerId,
      'managerName': manager?.name,
      'isActive': user.isActive,
    };

    await _userService.updateUser(user.id, updates);
  }

  @override
  Future<void> deleteUser(String userId) async {
    // Instead of hard delete, mark as inactive
    final updates = {'isActive': false};
    await _userService.updateUser(userId, updates);
  }

  @override
  Future<List<User>> getUsersByRole(UserRole role) async {
    final allUsers = await _userService.getAllUsers();
    return allUsers.where((user) => user.role == role && user.isActive).toList();
  }

  @override
  Future<List<User>> getUsersByManager(String managerId) async {
    return await _userService.getUsersByManager(managerId);
  }

  Future<void> _validateHierarchy(UserRole role, String? managerId) async {
    if (role == UserRole.employee) {
      if (managerId == null) {
        throw Exception('Employee must have a reporting manager');
      }
      // Verify the manager exists and is a manager or senior manager
      final manager = await _userService.getUser(managerId);
      if (manager == null) {
        throw Exception('Selected manager does not exist');
      }
      if (manager.role != UserRole.manager && manager.role != UserRole.seniorManager) {
        throw Exception('Employee can only report to a Manager or Senior Manager');
      }
    } else if (role == UserRole.manager) {
      if (managerId == null) {
        throw Exception('Manager must have a reporting senior manager');
      }
      // Verify the senior manager exists and is a senior manager
      final seniorManager = await _userService.getUser(managerId);
      if (seniorManager == null) {
        throw Exception('Selected senior manager does not exist');
      }
      if (seniorManager.role != UserRole.seniorManager) {
        throw Exception('Manager can only report to a Senior Manager');
      }
    }
    // Admin and Senior Manager don't need managers
  }

  @override
  Future<void> resetUserPassword(String email) async {
    await _userService.resetUserPassword(email);
  }
}