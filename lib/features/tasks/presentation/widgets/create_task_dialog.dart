import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/auth_state.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../providers/task_provider.dart';
import '../providers/task_providers.dart';
import '../../domain/entities/task.dart';
import '../../../../shared/models/user.dart';

class CreateTaskDialog extends ConsumerStatefulWidget {
  final User currentUser;

  const CreateTaskDialog({super.key, required this.currentUser});

  @override
  ConsumerState<CreateTaskDialog> createState() => _CreateTaskDialogState();
}

class _CreateTaskDialogState extends ConsumerState<CreateTaskDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  TaskPriority _selectedPriority = TaskPriority.medium;
  String? _selectedAssigneeId;
  DateTime? _selectedDueDate;
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Check if user has permission to create tasks
    if (widget.currentUser.role == UserRole.employee) {
      return AlertDialog(
        title: const Text('Access Denied'),
        content: const Text('You do not have permission to create tasks. Only managers and above can create tasks.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      );
    }

    final authState = ref.watch(authProvider);

    return AlertDialog(
      title: const Text('Create New Task'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Task Title',
                  hintText: 'Enter task title',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a task title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter task description',
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a task description';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<TaskPriority>(
                value: _selectedPriority,
                decoration: const InputDecoration(
                  labelText: 'Priority',
                ),
                items: TaskPriority.values.map((priority) {
                  return DropdownMenuItem<TaskPriority>(
                    value: priority,
                    child: Row(
                      children: [
                        Icon(Icons.flag, color: priority.color, size: 20),
                        const SizedBox(width: 8),
                        Text(priority.displayName),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedPriority = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              _buildAssigneeDropdown(),
              const SizedBox(height: 16),
              _buildDueDatePicker(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _createTask,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Create Task'),
        ),
      ],
    );
  }

  Widget _buildAssigneeDropdown() {
    final assignableUsersAsync = ref.watch(assignableUsersProvider(widget.currentUser));

    return assignableUsersAsync.when(
      data: (assignableUsers) {
        if (assignableUsers.isEmpty) {
          return TextFormField(
            decoration: const InputDecoration(
              labelText: 'Assign To',
              hintText: 'No users available to assign',
            ),
            enabled: false,
            validator: (value) {
              return 'No users available to assign tasks to';
            },
          );
        }

        return DropdownButtonFormField<String>(
          value: _selectedAssigneeId,
          decoration: const InputDecoration(
            labelText: 'Assign To',
            hintText: 'Select a user to assign the task',
          ),
          items: assignableUsers.map((user) {
            return DropdownMenuItem<String>(
              value: user.id,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _getRoleIcon(user.role),
                    size: 20,
                    color: _getRoleColor(user.role),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${user.name} (${user.role.displayName})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedAssigneeId = value;
            });
          },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please select a user to assign the task';
            }
            return null;
          },
        );
      },
      loading: () => const CircularProgressIndicator(),
      error: (error, stack) => TextFormField(
        decoration: InputDecoration(
          labelText: 'Assign To',
          hintText: 'Error loading users',
          errorText: 'Failed to load assignable users',
        ),
        enabled: false,
      ),
    );
  }

  IconData _getRoleIcon(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Icons.admin_panel_settings;
      case UserRole.seniorManager:
        return Icons.business_center;
      case UserRole.manager:
        return Icons.supervisor_account;
      case UserRole.employee:
        return Icons.person;
    }
  }

  Color _getRoleColor(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Colors.red;
      case UserRole.seniorManager:
        return Colors.orange;
      case UserRole.manager:
        return Colors.blue;
      case UserRole.employee:
        return Colors.green;
    }
  }

  Widget _buildDueDatePicker() {
    return InkWell(
      onTap: _selectDueDate,
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Due Date (Optional)',
          suffixIcon: Icon(Icons.calendar_today),
        ),
        child: Text(
          _selectedDueDate != null
              ? DateFormat('MMM d, y').format(_selectedDueDate!)
              : 'No due date',
          style: TextStyle(
            color: _selectedDueDate != null
                ? Theme.of(context).textTheme.bodyLarge?.color
                : Colors.grey,
          ),
        ),
      ),
    );
  }

  Future<void> _selectDueDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDueDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null) {
      setState(() {
        _selectedDueDate = pickedDate;
      });
    }
  }

  Future<void> _createTask() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedAssigneeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a user to assign the task')),
      );
      return;
    }

    // Get the selected assignee details
    final assignableUsersAsync = ref.read(assignableUsersProvider(widget.currentUser));
    final assignableUsers = await assignableUsersAsync.asData?.value ?? [];

    final selectedAssignee = assignableUsers.firstWhere(
      (user) => user.id == _selectedAssigneeId,
      orElse: () => throw Exception('Selected assignee not found'),
    );

    setState(() {
      _isLoading = true;
    });

    try {
      await ref.read(taskProvider.notifier).createTask(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        assignedById: widget.currentUser.id,
        assignedByName: widget.currentUser.name,
        assignedToId: selectedAssignee.id,
        assignedToName: selectedAssignee.name,
        priority: _selectedPriority,
        dueDate: _selectedDueDate,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task created successfully')),
        );
      }
      await ref.read(taskProvider.notifier)
    .loadTasks(userId: widget.currentUser.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create task: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}