class AppConstants {
  static const String appName = 'Employee Management System';
  static const String appVersion = '1.0.0';

  // API Endpoints (if using REST API)
  static const String baseUrl = 'https://api.yourcompany.com';

  // Collection names for Firestore
  static const String usersCollection = 'users';
  static const String tasksCollection = 'tasks';
  static const String attendanceCollection = 'attendance';
  static const String notificationsCollection = 'notifications';

  // Role-based permissions
  static const List<String> adminPermissions = [
    'create_user',
    'delete_user',
    'manage_roles',
    'view_all_reports',
    'approve_all_requests',
  ];

  static const List<String> seniorManagerPermissions = [
    'create_task',
    'assign_task',
    'view_subordinate_reports',
    'approve_attendance',
    'manage_managers',
  ];

  static const List<String> managerPermissions = [
    'create_task',
    'assign_task',
    'view_employee_reports',
    'approve_extra_tasks',
  ];

  static const List<String> employeePermissions = [
    'mark_attendance',
    'view_assigned_tasks',
    'request_regularization',
    'add_extra_tasks',
  ];
}