import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:employee_management_app/features/auth/presentation/pages/login_page.dart';
import 'package:employee_management_app/features/auth/presentation/pages/firebase_test_page.dart';
import 'package:employee_management_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:employee_management_app/features/auth/presentation/providers/auth_state.dart';
import 'package:employee_management_app/features/attendance/presentation/pages/dashboard_page.dart';
import 'package:employee_management_app/features/reports/presentation/pages/reports_page.dart';
import 'package:employee_management_app/features/attendance/presentation/pages/attendance_page.dart';
import 'package:employee_management_app/features/attendance/presentation/pages/pending_requests_page.dart';
import 'package:employee_management_app/features/tasks/presentation/pages/tasks_page.dart';
import 'package:employee_management_app/features/tasks/presentation/pages/task_detail_page.dart';
import 'package:employee_management_app/features/admin/presentation/pages/user_management_page.dart';
import 'package:employee_management_app/shared/models/user.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final isLoggedIn = authState is AuthAuthenticated;

      final isLoginRoute = state.matchedLocation == '/login';

      if (!isLoggedIn && !isLoginRoute) {
        return '/login';
      }

      if (isLoggedIn && isLoginRoute) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/firebase-test',
        builder: (context, state) => const FirebaseTestPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardPage(),
        routes: [
          GoRoute(
            path: 'attendance',
            builder: (context, state) => const AttendancePage(),
            routes: [
              GoRoute(
                path: 'pending-requests',
                builder: (context, state) => const PendingRequestsPage(),
              ),
            ],
          ),
          GoRoute(
            path: 'tasks',
            builder: (context, state) => const TasksPage(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => TaskDetailPage(
                  taskId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'reports',
            builder: (context, state) => const ReportsPage(),
          ),
          GoRoute(
            path: 'admin',
            builder: (context, state) => const AdminPage(),
          ),
        ],
      ),
    ],
  );
});

// Placeholder pages - will be implemented
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            onPressed: () => ref.read(authProvider.notifier).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: authState is AuthAuthenticated
          ? _DashboardContent(user: authState.user)
          : const Center(child: CircularProgressIndicator()),
      drawer: _buildDrawer(context, ref),
    );
  }

  Widget _buildDrawer(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    if (authState is! AuthAuthenticated) return const SizedBox.shrink();

    final user = authState.user;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(user.name),
            accountEmail: Text(user.email),
            currentAccountPicture: CircleAvatar(
              child: Text(user.name[0].toUpperCase()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard),
            title: const Text('Dashboard'),
            onTap: () => context.go('/dashboard'),
          ),
          ListTile(
            leading: const Icon(Icons.access_time),
            title: const Text('Attendance'),
            onTap: () => context.go('/dashboard/attendance'),
          ),
          if (user.role.level >= UserRole.manager.level)
            ListTile(
              leading: const Icon(Icons.pending_actions),
              title: const Text('Pending Requests'),
              onTap: () => context.go('/dashboard/attendance/pending-requests'),
            ),
          ListTile(
            leading: const Icon(Icons.task),
            title: const Text('Tasks'),
            onTap: () => context.go('/dashboard/tasks'),
          ),
          if (user.role.level >= UserRole.manager.level)
            ListTile(
              leading: const Icon(Icons.report),
              title: const Text('Reports'),
              onTap: () => context.go('/dashboard/reports'),
            ),
          if (user.role == UserRole.admin)
            ListTile(
              leading: const Icon(Icons.admin_panel_settings),
              title: const Text('Admin'),
              onTap: () => context.go('/dashboard/admin'),
            ),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome, ${user.name}!',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Role: ${user.role.displayName}',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 4),
          Text(
            'Reports To: ${user.managerName}',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _DashboardCard(
                  title: 'Attendance',
                  icon: Icons.access_time,
                  onTap: () => context.go('/dashboard/attendance'),
                ),
                _DashboardCard(
                  title: 'Tasks',
                  icon: Icons.task,
                  onTap: () => context.go('/dashboard/tasks'),
                ),
                if (user.role.level >= UserRole.manager.level)
                  _DashboardCard(
                    title: 'Reports',
                    icon: Icons.report,
                    onTap: () => context.go('/dashboard/reports'),
                  ),
                if (user.role == UserRole.admin)
                  _DashboardCard(
                    title: 'Admin',
                    icon: Icons.admin_panel_settings,
                    onTap: () => context.go('/dashboard/admin'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: Theme.of(context).primaryColor),
              const SizedBox(height: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// class ReportsPage extends StatelessWidget {
//   const ReportsPage({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Reports')),
//       body: const Center(child: Text('Reports')),
//     );
//   }
// }

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const UserManagementPage();
  }
}