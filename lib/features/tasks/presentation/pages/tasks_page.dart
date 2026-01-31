import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/auth_state.dart';
import '../providers/task_provider.dart';
import '../providers/task_providers.dart';
import '../widgets/create_task_dialog.dart';
import '../widgets/task_details_dialog.dart';
import '../../domain/entities/task.dart';
import 'package:employee_management_app/shared/models/user.dart';

class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key});

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> with TickerProviderStateMixin {
  late TabController _tabController;
  bool _showCreateTask = false;

  // @override
  // void initState() {
  //   super.initState();
  //   _tabController = TabController(length: 4, vsync: this);
  // }

    @override
    void initState() {
      super.initState();
      _tabController = TabController(length: 4, vsync: this);

      Future.microtask(() {
        final authState = ref.read(authProvider);
        if (authState is AuthAuthenticated) {
          ref.read(taskProvider.notifier).loadTasks(userId: authState.user.id);
        }
      });
    }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final taskState = ref.watch(taskProvider);

    if (authState is! AuthAuthenticated) {
      return const Center(child: Text('Please login to access tasks'));
    }

    final user = authState.user;

    // Load tasks when user changes
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   ref.read(taskProvider.notifier).loadTasks(userId: user.id);
    // });




    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'My Tasks'),
            Tab(text: 'Assigned'),
            Tab(text: 'Overdue'),
            Tab(text: 'Completed'),
          ],
        ),
        actions: [
          if (user.role == UserRole.manager ||
              user.role == UserRole.seniorManager ||
              user.role == UserRole.admin)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _showCreateTaskDialog(context, user),
            ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTaskList(taskState.tasks.where((task) =>
            task.assignedToId == user.id && task.status != TaskStatus.completed).toList(), user),
          _buildAssignedByTasks(user),
          _buildOverdueTasks(user),
          _buildTaskList(taskState.tasks.where((task) =>
            task.status == TaskStatus.completed).toList(), user),
        ],
      ),
      floatingActionButton: (user.role == UserRole.manager ||
          user.role == UserRole.seniorManager ||
          user.role == UserRole.admin)
        ? FloatingActionButton(
            onPressed: () => _showCreateTaskDialog(context, user),
            child: const Icon(Icons.add),
          )
        : null,
    );
  }

  Widget _buildTaskList(List<Task> tasks, User user) {
    if (tasks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.task_alt, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No tasks found', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _showTaskDetails(context, task, user),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          task.title,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      _buildStatusChip(task.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    task.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.person, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        task.assignedToName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.flag, size: 16, color: task.priority.color),
                      const SizedBox(width: 4),
                      Text(
                        task.priority.displayName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: task.priority.color,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  if (task.dueDate != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 16,
                          color: _isOverdue(task) ? Colors.red : Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Due: ${DateFormat('MMM d, y').format(task.dueDate!)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: _isOverdue(task) ? Colors.red : Colors.grey[600],
                            fontWeight: _isOverdue(task) ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverdueTasks(User user) {
    final taskState = ref.watch(taskProvider);

    return FutureBuilder<List<Task>>(
      future: ref.read(taskProvider.notifier).getOverdueTasks(user.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final overdueTasks = snapshot.data ?? [];
        return _buildTaskList(overdueTasks, user);
      },
    );
  }

    Widget _buildAssignedByTasks(User user) {
    final taskState = ref.watch(taskProvider);

    return FutureBuilder<List<Task>>(
      future: ref.read(taskProvider.notifier).getTasksAssignedBy(userId: user.id, assignedTo: false),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final assignedByTasks = snapshot.data ?? [];
        return _buildTaskList(assignedByTasks, user);
      },
    );
  }

  Widget _buildStatusChip(TaskStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: status.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: status.color),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          color: status.color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  bool _isOverdue(Task task) {
    if (task.dueDate == null) return false;
    return task.dueDate!.isBefore(DateTime.now()) &&
           task.status != TaskStatus.completed;
  }

  void _showCreateTaskDialog(BuildContext context, User user) {
    showDialog(
      context: context,
      builder: (context) => CreateTaskDialog(currentUser: user),
    );
  }

  void _showTaskDetails(BuildContext context, Task task, User user) {
    showDialog(
      context: context,
      builder: (context) => TaskDetailsDialog(task: task, currentUser: user),
    );
  }
}