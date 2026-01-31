import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/task_provider.dart';
import '../providers/task_providers.dart';
import '../../domain/entities/task.dart';
import '../../../../shared/models/user.dart';

class TaskDetailsDialog extends ConsumerStatefulWidget {
  final Task task;
  final User currentUser;

  const TaskDetailsDialog({
    super.key,
    required this.task,
    required this.currentUser,
  });

  @override
  ConsumerState<TaskDetailsDialog> createState() => _TaskDetailsDialogState();
}

class _TaskDetailsDialogState extends ConsumerState<TaskDetailsDialog> {
  final _commentController = TextEditingController();
  bool _isUpdatingStatus = false;
  bool _isAddingComment = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final currentUser = widget.currentUser;

    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),

            const Divider(),

            // Task Details
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status and Priority
                    Row(
                      children: [
                        _buildStatusChip(task.status),
                        const SizedBox(width: 12),
                        _buildPriorityChip(task.priority),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Description
                    Text(
                      'Description',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      task.description,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),

                    const SizedBox(height: 16),

                    // Assignment Info
                    _buildInfoRow('Assigned to', task.assignedToName),
                    _buildInfoRow('Assigned by', task.assignedByName),
                    _buildInfoRow('Created', DateFormat('MMM d, y HH:mm').format(task.createdAt)),

                    if (task.dueDate != null)
                      _buildInfoRow(
                        'Due Date',
                        DateFormat('MMM d, y').format(task.dueDate!),
                        isOverdue: _isOverdue(task),
                      ),

                    if (task.completedAt != null)
                      _buildInfoRow('Completed', DateFormat('MMM d, y HH:mm').format(task.completedAt!)),

                    const SizedBox(height: 24),

                    // Status Update (if user can update)
                    if (_canUpdateStatus(currentUser, task))
                      _buildStatusUpdateSection(currentUser, task),

                    const SizedBox(height: 24),

                    // Comments Section
                    _buildCommentsSection(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(TaskStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: status.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: status.color),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          color: status.color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildPriorityChip(TaskPriority priority) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: priority.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: priority.color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag, color: priority.color, size: 16),
          const SizedBox(width: 4),
          Text(
            priority.displayName,
            style: TextStyle(
              color: priority.color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isOverdue = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isOverdue ? Colors.red : null,
                fontWeight: isOverdue ? FontWeight.bold : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusUpdateSection(User currentUser, Task task) {
    final task = widget.task;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Update Status',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: TaskStatus.values.where((status){
            if(currentUser.id==task.assignedToId && status==TaskStatus.cancelled){
              return false;
            }
            return true;
          }).map((status) {
            final isSelected = task.status == status;
            return ElevatedButton(
              onPressed: isSelected || _isUpdatingStatus
                  ? null
                  : () => _updateTaskStatus(status),
              style: ElevatedButton.styleFrom(
                backgroundColor: isSelected ? status.color : null,
                foregroundColor: isSelected ? Colors.white : status.color,
              ),
              child: _isUpdatingStatus
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(status.displayName),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCommentsSection() {
    final task = widget.task;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Comments',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),

        // Add Comment
        if (_canAddComments(widget.currentUser, task))
          Column(
            children: [
              TextField(
                controller: _commentController,
                decoration: const InputDecoration(
                  hintText: 'Add a comment...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: _isAddingComment ? null : _addComment,
                  child: _isAddingComment
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Add Comment'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),

        // Comments List
        if (task.comments.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No comments yet', style: TextStyle(color: Colors.grey)),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: task.comments.length,
            itemBuilder: (context, index) {
              final comment = task.comments[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            comment.userName,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            DateFormat('MMM d, HH:mm').format(comment.createdAt),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        comment.content,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  bool _canUpdateStatus(User currentUser, Task task) {
    // Allow status updates if user is assigned to the task or is a manager/admin
    return task.assignedToId == currentUser.id ||
           currentUser.role == UserRole.manager ||
           currentUser.role == UserRole.seniorManager ||
           currentUser.role == UserRole.admin;
  }

  bool _canAddComments(User currentUser, Task task) {
    // Allow comments if user is assigned to the task or assigned the task
    return task.assignedToId == currentUser.id ||
           task.assignedById == currentUser.id ||
           currentUser.role == UserRole.manager ||
           currentUser.role == UserRole.seniorManager ||
           currentUser.role == UserRole.admin;
  }

  bool _isOverdue(Task task) {
    if (task.dueDate == null) return false;
    return task.dueDate!.isBefore(DateTime.now()) &&
           task.status != TaskStatus.completed;
  }

  Future<void> _updateTaskStatus(TaskStatus status) async {
    setState(() {
      _isUpdatingStatus = true;
    });

    try {
      await ref.read(taskProvider.notifier).updateTaskStatus(widget.task.id, status);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Task status updated to ${status.displayName}')),
        );
        // Close dialog to refresh the UI
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update task status: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingStatus = false;
        });
      }
    }
  }

  Future<void> _addComment() async {
    if (_commentController.text.trim().isEmpty) return;

    setState(() {
      _isAddingComment = true;
    });

    try {
      final comment = TaskComment(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        taskId: widget.task.id,
        userId: widget.currentUser.id,
        userName: widget.currentUser.name,
        content: _commentController.text.trim(),
        createdAt: DateTime.now(),
      );

      await ref.read(taskProvider.notifier).addComment(widget.task.id, comment);

      _commentController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Comment added successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add comment: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAddingComment = false;
        });
      }
    }
  }
}