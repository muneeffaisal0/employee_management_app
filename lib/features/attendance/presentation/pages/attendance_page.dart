import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/auth_state.dart';
import '../providers/attendance_provider.dart';
import '../../domain/entities/attendance_record.dart';
import 'package:employee_management_app/shared/models/user.dart';

class AttendancePage extends ConsumerStatefulWidget {
  const AttendancePage({super.key});

  @override
  ConsumerState<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends ConsumerState<AttendancePage> {
  bool _isCheckingIn = false;
  bool _isCheckingOut = false;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final attendanceState = ref.watch(attendanceProvider);

    if (authState is! AuthAuthenticated) {
      return const Center(child: Text('Please login to access attendance'));
    }

    final user = authState.user;
    final todayRecord = ref.watch(attendanceProvider.notifier).getTodayRecord(user.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => _navigateToHistory(context),
          ),
          if (user.role == UserRole.manager || user.role == UserRole.seniorManager)
            IconButton(
              icon: const Icon(Icons.pending_actions),
              onPressed: () => _navigateToPendingRequests(context),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTodayCard(todayRecord, user),
            const SizedBox(height: 24),
            _buildQuickActions(todayRecord, user),
            const SizedBox(height: 24),
            _buildMonthlyCalendar(user),
            const SizedBox(height: 24),
            _buildRecentRecords(user),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayCard(AttendanceRecord? todayRecord, User user) {
    final now = DateTime.now();
    final formattedDate = DateFormat('EEEE, MMMM d, y').format(now);

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              formattedDate,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            if (todayRecord == null)
              _buildNoRecordCard()
            else
              _buildRecordCard(todayRecord),
          ],
        ),
      ),
    );
  }

  Widget _buildNoRecordCard() {
    return Column(
      children: [
        Icon(
          Icons.access_time,
          size: 48,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 8),
        Text(
          'No attendance marked today',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Mark your attendance to get started',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildRecordCard(AttendanceRecord record) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: record.status.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: record.status.color),
          ),
          child: Text(
            record.status.displayName,
            style: TextStyle(
              color: record.status.color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (record.checkInTime != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.login, size: 20),
              const SizedBox(width: 8),
              Text(
                'Check-in: ${DateFormat('HH:mm').format(record.checkInTime!)}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        if (record.checkOutTime != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout, size: 20),
              const SizedBox(width: 8),
              Text(
                'Check-out: ${DateFormat('HH:mm').format(record.checkOutTime!)}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        if (record.totalHours != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.schedule, size: 20),
              const SizedBox(width: 8),
              Text(
                'Total Hours: ${record.totalHours!.inHours}h ${record.totalHours!.inMinutes % 60}m',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
        if (record.isRegularizationRequested && !record.isRegularizationApproved) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange),
            ),
            child: Text(
              'Regularization requested',
              style: TextStyle(color: Colors.orange[800]),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuickActions(AttendanceRecord? todayRecord, User user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                icon: Icons.login,
                label: 'Check In',
                onPressed: todayRecord?.checkInTime == null
                    ? () => _checkIn(user)
                    : null,
                isLoading: _isCheckingIn,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildActionButton(
                icon: Icons.logout,
                label: 'Check Out',
                onPressed: todayRecord?.checkInTime != null && todayRecord?.checkOutTime == null
                    ? () => _checkOut(user)
                    : null,
                isLoading: _isCheckingOut,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.edit_document),
            label: const Text('Request Regularization'),
            onPressed: () => _requestRegularization(todayRecord, specificDate: null),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required bool isLoading,
  }) {
    return ElevatedButton.icon(
      icon: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon),
      label: Text(label),
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
    );
  }

  Widget _buildRecentRecords(User user) {
    final records = ref.watch(attendanceProvider.notifier).getRecordsForUser(user.id).take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Records',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            TextButton(
              onPressed: () => _navigateToHistory(context),
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (records.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Text('No attendance records yet'),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: record.status.color.withOpacity(0.1),
                    child: Icon(
                      record.status == AttendanceStatus.present
                          ? Icons.check_circle
                          : record.status == AttendanceStatus.absent
                              ? Icons.cancel
                              : Icons.warning,
                      color: record.status.color,
                    ),
                  ),
                  title: Text(DateFormat('MMM d, y').format(record.date)),
                  subtitle: Text(record.status.displayName),
                  trailing: record.totalHours != null
                      ? Text('${record.totalHours!.inHours}h ${record.totalHours!.inMinutes % 60}m')
                      : null,
                ),
              );
            },
          ),
      ],
    );
  }

  Future<void> _checkIn(User user) async {
    setState(() => _isCheckingIn = true);
    try {
      await ref.read(attendanceProvider.notifier).markAttendance(
        userId: user.id,
        status: AttendanceStatus.present,
        checkInTime: DateTime.now(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checked in successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to check in: $e')),
        );
      }
    } finally {
      setState(() => _isCheckingIn = false);
    }
  }

  Future<void> _checkOut(User user) async {
    setState(() => _isCheckingOut = true);
    try {
      final todayRecord = ref.read(attendanceProvider.notifier).getTodayRecord(user.id);
      if (todayRecord?.checkInTime != null) {
        await ref.read(attendanceProvider.notifier).markAttendance(
          userId: user.id,
          status: AttendanceStatus.present,
          checkInTime: todayRecord!.checkInTime,
          checkOutTime: DateTime.now(),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Checked out successfully!')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to check out: $e')),
        );
      }
    } finally {
      setState(() => _isCheckingOut = false);
    }
  }

  Future<void> _requestRegularization(AttendanceRecord? record, {DateTime? specificDate}) async {
    final authState = ref.read(authProvider);
    if (authState is! AuthAuthenticated) return;

    final user = authState.user;
    final reasonController = TextEditingController();
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    // State for date and time pickers
    DateTime selectedDate = specificDate ?? record?.date ?? todayDate;
    TimeOfDay? selectedCheckInTime;
    TimeOfDay? selectedCheckOutTime;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Request Regularization'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Date Picker - Only current and previous month, no future dates
                InkWell(
                  onTap: () async {
                    final now = DateTime.now();
                    // Calculate first day of previous month
                    final firstDate = DateTime(now.year, now.month - 1, 1);
                    // Calculate last day of current month
                    final lastDate = DateTime(now.year, now.month + 1, 0);

                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: selectedDate.isAfter(lastDate) || selectedDate.isBefore(firstDate)
                        ? now
                        : selectedDate,
                      firstDate: firstDate,
                      lastDate: lastDate,
                      selectableDayPredicate: (date) => !date.isAfter(now), // No future dates
                    );
                    if (pickedDate != null) {
                      setState(() => selectedDate = pickedDate);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Attendance Date',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(DateFormat('MMM d, y').format(selectedDate)),
                  ),
                ),
                const SizedBox(height: 16),

                // Check-in Time Picker
                InkWell(
                  onTap: () async {
                    final pickedTime = await showTimePicker(
                      context: context,
                      initialTime: selectedCheckInTime ?? const TimeOfDay(hour: 9, minute: 0),
                    );
                    if (pickedTime != null) {
                      setState(() => selectedCheckInTime = pickedTime);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Check-in Time',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.access_time),
                    ),
                    child: Text(selectedCheckInTime?.format(context) ?? 'Select time'),
                  ),
                ),
                const SizedBox(height: 16),

                // Check-out Time Picker
                InkWell(
                  onTap: () async {
                    final pickedTime = await showTimePicker(
                      context: context,
                      initialTime: selectedCheckOutTime ?? const TimeOfDay(hour: 17, minute: 0),
                    );
                    if (pickedTime != null) {
                      setState(() => selectedCheckOutTime = pickedTime);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Check-out Time',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.access_time),
                    ),
                    child: Text(selectedCheckOutTime?.format(context) ?? 'Select time'),
                  ),
                ),
                const SizedBox(height: 16),

                // Reason Text Field
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Reason',
                    hintText: 'Please provide a reason for regularization',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );

    if (result == true && reasonController.text.isNotEmpty) {
      try {
        // Create DateTime objects from selected date and times
        DateTime? requestedCheckIn;
        DateTime? requestedCheckOut;

        if (selectedCheckInTime != null) {
          requestedCheckIn = DateTime(
            selectedDate.year,
            selectedDate.month,
            selectedDate.day,
            selectedCheckInTime!.hour,
            selectedCheckInTime!.minute,
          );
        }

        if (selectedCheckOutTime != null) {
          requestedCheckOut = DateTime(
            selectedDate.year,
            selectedDate.month,
            selectedDate.day,
            selectedCheckOutTime!.hour,
            selectedCheckOutTime!.minute,
          );
        }

        // Create or update record with requested times
        AttendanceRecord recordToUpdate = record ?? AttendanceRecord(
          id: '${user.id}_${selectedDate.millisecondsSinceEpoch}',
          userId: user.id,
          date: selectedDate,
          status: AttendanceStatus.absent,
        );

        // Update the record with requested times
        recordToUpdate = recordToUpdate.copyWith(
          requestedCheckInTime: requestedCheckIn,
          requestedCheckOutTime: requestedCheckOut,
        );

        await ref.read(attendanceProvider.notifier).requestRegularization(
          recordId: recordToUpdate.id,
          reason: reasonController.text,
          requestedCheckInTime: requestedCheckIn,
          requestedCheckOutTime: requestedCheckOut,
          selectedDate: selectedDate,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Regularization request submitted!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to submit request: $e')),
          );
        }
      }
    }
  }

  Widget _buildMonthlyCalendar(User user) {
    final now = DateTime.now();
    print('Building monthly calendar for user: ${user.id}');
    
    // Generate list of months for dropdown (current month and 5 previous months)
    final months = <DateTime>[];
    for (int i = 0; i < 6; i++) {
      months.add(DateTime(now.year, now.month - i, 1));
    }
    print('Generated ${months.length} months for dropdown');

    // Get all days for selected month
    final days = <DateTime>[];
    final daysInMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    
    for (int day = 1; day <= daysInMonth; day++) {
      days.add(DateTime(_selectedMonth.year, _selectedMonth.month, day));
    }
    print('Generated ${days.length} days for selected month: $_selectedMonth');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Monthly Attendance Overview',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(8),
                color: Theme.of(context).colorScheme.surface,
              ),
              child: DropdownButton<DateTime>(
                value: _selectedMonth,
                underline: const SizedBox.shrink(), // Remove default underline
                icon: Icon(
                  Icons.arrow_drop_down,
                  color: Theme.of(context).colorScheme.primary,
                ),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                dropdownColor: Theme.of(context).colorScheme.surface,
                elevation: 4,
                borderRadius: BorderRadius.circular(8),
                items: months.map((month) {
                  return DropdownMenuItem<DateTime>(
                    value: month,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        DateFormat('MMMM yyyy').format(month),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (DateTime? newMonth) {
                  if (newMonth != null) {
                    setState(() {
                      _selectedMonth = newMonth;
                    });
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 400, // Reduced height since we simplified the content
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
            ),
            itemCount: days.length,
            itemBuilder: (context, index) {
              final date = days[index];
              final record = ref.watch(attendanceProvider.notifier).getRecordForDate(user.id, date);

              return _buildCalendarDay(date, record, user);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarDay(DateTime date, AttendanceRecord? record, User user) {
    final isToday = date.year == DateTime.now().year &&
                   date.month == DateTime.now().month &&
                   date.day == DateTime.now().day;
    final isPastDay = date.isBefore(DateTime.now());

    final hasRecord = record != null;
    final isRegularizationRequested = record?.isRegularizationRequested ?? false;
    final isRegularizationApproved = record?.isRegularizationApproved ?? false;

    Color backgroundColor;
    Color textColor = Colors.black;
    String statusText = '';

    if (isRegularizationApproved) {
      // Show the actual status after approval
      switch (record!.status) {
        case AttendanceStatus.present:
          backgroundColor = Colors.green.shade100;
          break;
        case AttendanceStatus.halfDay:
          backgroundColor = Colors.yellow.shade100;
          break;
        case AttendanceStatus.late:
          backgroundColor = Colors.orange.shade100;
          break;
        case AttendanceStatus.absent:
        default:
          backgroundColor = Colors.red.shade100;
          break;
      }
      statusText = record.status.displayName[0]; // First letter
    } else if (isRegularizationRequested) {
      backgroundColor = Colors.orange.shade100;
      statusText = 'P'; // Pending
    } else if (hasRecord) {
      switch (record!.status) {
        case AttendanceStatus.present:
          backgroundColor = Colors.green.shade100;
          break;
        case AttendanceStatus.halfDay:
          backgroundColor = Colors.yellow.shade100;
          break;
        case AttendanceStatus.late:
          backgroundColor = Colors.orange.shade100;
          break;
        case AttendanceStatus.absent:
        default:
          backgroundColor = Colors.red.shade100;
          break;
      }
      statusText = record.status.displayName[0]; // First letter
    } else if (isPastDay) {
      // Past days without records should show as absent
      backgroundColor = Colors.red.shade100;
      statusText = 'A'; // Absent
    } else {
      // Future days show as empty
      backgroundColor = Colors.grey.shade100;
      statusText = '';
    }

    return InkWell(
      onTap: () => _requestRegularization(record, specificDate: date),
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: isToday ? Border.all(color: Theme.of(context).primaryColor, width: 2) : null,
        ),
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date with month
            Text(
              DateFormat('MMM d').format(date),
              style: TextStyle(
                fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                color: textColor,
                fontSize: 12,
              ),
            ),
            // Status text
            if (statusText.isNotEmpty)
              Text(
                statusText,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: textColor.withOpacity(0.7),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _navigateToHistory(BuildContext context) {
    // TODO: Navigate to attendance history page
  }

  void _navigateToPendingRequests(BuildContext context) {
    context.go('/dashboard/attendance/pending-requests');
  }
}