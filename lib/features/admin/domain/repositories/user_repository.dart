import '../../../../shared/models/user.dart';

abstract class UserRepository {
  Future<List<User>> getAllUsers();
  Future<User> createUser({
    required String email,
    required String name,
    required UserRole role,
    String? managerId,
    String? password,
  });
  Future<void> updateUser(User user);
  Future<void> deleteUser(String userId);
  Future<List<User>> getUsersByRole(UserRole role);
  Future<List<User>> getUsersByManager(String managerId);
  Future<void> resetUserPassword(String email);
}