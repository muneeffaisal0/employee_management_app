import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/user.dart';
import '../../../../core/services/user_service.dart';

// User Service Provider
final userServiceProvider = Provider<UserService>((ref) {
  return UserService();
});

// All Users Provider
final allUsersProvider = FutureProvider<List<User>>((ref) async {
  final userService = ref.watch(userServiceProvider);
  return userService.getAllUsers();
});

// Assignable Users Provider - users that current user can assign tasks to
final assignableUsersProvider = FutureProvider.family<List<User>, User>((ref, currentUser) async {
  final userService = ref.watch(userServiceProvider);
  final allUsers = await userService.getAllUsers();

  // Filter users based on current user's role and hierarchy
  return _getAssignableUsers(currentUser, allUsers);
});

List<User> _getAssignableUsers(User currentUser, List<User> allUsers) {
  switch (currentUser.role) {
    case UserRole.admin:
      // Admin can assign to anyone except other admins
      return allUsers.where((user) => user.role != UserRole.admin && user.isActive).toList();

    case UserRole.seniorManager:
      // Senior manager can assign to:
      // 1. Managers who report directly to them
      // 2. Employees who report directly to them
      // 3. Employees who report to managers under them
      final directReports = allUsers.where((user) =>
        user.managerId == currentUser.id &&
        user.isActive
      ).toList();

      // Get managers under this senior manager
      final managersUnderSenior = directReports.where((user) => user.role == UserRole.manager).toList();

      // Get employees under those managers
      final employeesUnderManagers = allUsers.where((user) =>
        managersUnderSenior.any((manager) => manager.id == user.managerId) &&
        user.role == UserRole.employee &&
        user.isActive
      ).toList();

      return [...directReports, ...employeesUnderManagers];

    case UserRole.manager:
      // Manager can assign to employees who report directly to them
      return allUsers.where((user) =>
        user.managerId == currentUser.id &&
        user.role == UserRole.employee &&
        user.isActive
      ).toList();

    case UserRole.employee:
      // Employees cannot assign tasks to others
      return [];
  }
}