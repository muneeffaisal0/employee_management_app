import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/auth_state.dart';
import '../providers/attendance_provider.dart';
import '../../domain/entities/attendance_record.dart';
import 'package:employee_management_app/shared/models/user.dart';

class PendingRequestsPage extends ConsumerStatefulWidget {
  const PendingRequestsPage({super.key});

  @override
  ConsumerState<PendingRequestsPage> createState() => _PendingRequestsPageState();
}

class _PendingRequestsPageState extends ConsumerState<PendingRequestsPage> {
  List<AttendanceRecord> _pendingRequests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPendingRequests();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh data when returning to this page
    _loadPendingRequests();
  }

  Future<void> _loadPendingRequests() async {
    setState(() => _isLoading = true);
    try {
      final authState = ref.read(authProvider);
      if (authState is! AuthAuthenticated) {
        print('User not authenticated');
        return;
      }

      final currentUser = authState.user;
      print('Loading pending requests for user: ${currentUser.id} (${currentUser.role})');

      final requests = await ref.read(attendanceProvider.notifier).getPendingRegularizations(
        managerId: currentUser.id, // Pass current user ID for potential future filtering
      );
      print('Received ${requests.length} requests from provider');

      // Filter out any records that might have been approved/rejected but not yet updated in the query
      final filteredRequests = requests.where((record) =>
        record.regularizationRequestedAt != null &&
        record.regularizationApprovedAt == null
      ).toList();

      print('After filtering: ${filteredRequests.length} pending requests');
      for (var request in filteredRequests) {
        print('Pending request: ${request.id}, User: ${request.userId}, Date: ${request.date}');
      }

      setState(() => _pendingRequests = filteredRequests);
    } catch (e) {
      print('Error loading pending requests: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load pending requests: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    if (authState is! AuthAuthenticated) {
      return const Center(child: Text('Please login to access this page'));
    }

    final user = authState.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pending Regularization Requests'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPendingRequests,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadPendingRequests,
              child: _pendingRequests.isEmpty
                  ? _buildEmptyState()
                  : _buildRequestsList(_pendingRequests, user),
            ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 64,
            color: Colors.grey,
          ),
          SizedBox(height: 16),
          Text(
            'No pending requests',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'All regularization requests have been processed',
            style: TextStyle(
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeName(String userId) {
  return FutureBuilder<String>(
    future: ref
        .read(attendanceProvider.notifier)
        .getUserName(userId),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Text('Employee Name: Loading...');
      }

      if (snapshot.hasError || !snapshot.hasData) {
        return const Text('Employee Name: Unknown');
      }

      return Text(
        'Employee Name: ${snapshot.data!}',
        style: Theme.of(context).textTheme.bodyMedium,
      );
    },
  );
}


  Widget _buildRequestsList(List<AttendanceRecord> requests, User currentUser) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final record = requests[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('EEEE, MMMM d, y').format(record.date),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: record.status.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: record.status.color),
                      ),
                      child: Text(
                        record.status.displayName,
                        style: TextStyle(
                          color: record.status.color,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Employee ID: ${record.userId}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                _buildEmployeeName(record.userId),
                const SizedBox(height: 8),
                Text(
                  'Requested: ${DateFormat('MMM d, y HH:mm').format(record.regularizationRequestedAt!)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 12),
                // Display requested attendance times
                if (record.requestedCheckInTime != null || record.requestedCheckOutTime != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Requested Attendance Times:',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (record.requestedCheckInTime != null)
                          Row(
                            children: [
                              const Icon(Icons.login, size: 16, color: Colors.blue),
                              const SizedBox(width: 8),
                              Text(
                                'Check-in: ${DateFormat('HH:mm').format(record.requestedCheckInTime!)}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        if (record.requestedCheckOutTime != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.logout, size: 16, color: Colors.blue),
                              const SizedBox(width: 8),
                              Text(
                                'Check-out: ${DateFormat('HH:mm').format(record.requestedCheckOutTime!)}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  'Reason:',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  record.regularizationReason ?? 'No reason provided',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                // Only show action buttons if the request is still pending
                if (record.regularizationApprovedAt == null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.close, color: Colors.red),
                        label: const Text('Reject'),
                        onPressed: () => _showApprovalDialog(
                          context,
                          record,
                          currentUser,
                          false,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Approve'),
                        onPressed: () => _showApprovalDialog(
                          context,
                          record,
                          currentUser,
                          true,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  // Show approval/rejection status
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: record.status == AttendanceStatus.present
                          ? Colors.green.withOpacity(0.1)
                          : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: record.status == AttendanceStatus.present
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          record.status == AttendanceStatus.present
                              ? Icons.check_circle
                              : Icons.cancel,
                          color: record.status == AttendanceStatus.present
                              ? Colors.green
                              : Colors.red,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          record.status == AttendanceStatus.present
                              ? 'Approved'
                              : 'Rejected',
                          style: TextStyle(
                            color: record.status == AttendanceStatus.present
                                ? Colors.green
                                : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showApprovalDialog(
    BuildContext context,
    AttendanceRecord record,
    User currentUser,
    bool isApproved,
  ) {
    final commentController = TextEditingController();
    final statusController = TextEditingController(
      text: isApproved ? AttendanceStatus.present.displayName : AttendanceStatus.absent.displayName,
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isApproved ? 'Approve Request' : 'Reject Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Process regularization request for ${DateFormat('MMM d, y').format(record.date)}',
            ),
            const SizedBox(height: 16),
            if (isApproved) ...[
              TextField(
                controller: statusController,
                decoration: const InputDecoration(
                  labelText: 'New Status',
                  hintText: 'Present, Absent, Late, etc.',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: commentController,
              decoration: InputDecoration(
                labelText: isApproved ? 'Approval Comment (Optional)' : 'Rejection Reason',
                hintText: isApproved
                    ? 'Add any comments about the approval'
                    : 'Please provide a reason for rejection',
                border: const OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => _processApproval(
              record,
              currentUser,
              isApproved,
              commentController.text,
              statusController.text,
            ),
            child: Text(isApproved ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
  }


  Future<void> _processApproval(
    AttendanceRecord record,
    User currentUser,
    bool isApproved,
    String comment,
    String statusText,
  ) async {
    Navigator.of(context).pop(); // Close dialog

    try {
      AttendanceStatus newStatus;
      if (isApproved) {
        // Parse the status from text
        newStatus = AttendanceStatus.values.firstWhere(
          (status) => status.displayName.toLowerCase() == statusText.toLowerCase(),
          orElse: () => AttendanceStatus.present,
        );
      } else {
        // Keep the original status for rejection
        newStatus = record.status;
      }

      print('Processing approval for record ${record.id}: approved=$isApproved, newStatus=$newStatus');

      await ref.read(attendanceProvider.notifier).approveRegularization(
        recordId: record.id,
        approvedBy: currentUser.id,
        newStatus: newStatus,
        comment: comment.isNotEmpty ? comment : null,
      );

      print('Approval processed successfully, reloading pending requests...');

      // Reload pending requests after processing
      await _loadPendingRequests();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isApproved
                  ? 'Regularization request approved successfully!'
                  : 'Regularization request rejected successfully!',
            ),
            backgroundColor: isApproved ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error processing approval: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to process request: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}