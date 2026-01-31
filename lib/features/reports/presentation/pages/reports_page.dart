import 'package:employee_management_app/features/attendance/domain/entities/attendance_record.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/auth_state.dart';
import '../../../../shared/models/user.dart';
import '../providers/report_provider.dart';
import '../../services/excel_report_service.dart';

enum ReportType {
  attendance,
  task,
}

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  int selectedMonth = DateTime.now().month;
  int selectedYear = DateTime.now().year;
  ReportType selectedReportType = ReportType.attendance;

  bool isLoading = false;
  String? error;

  List<AttendanceReportRow> attendanceRows = [];
  List<TaskReportRow> taskRows = [];

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    if (authState is! AuthAuthenticated) {
      return const Scaffold(
        body: Center(child: Text('Please login')),
      );
    }

    final user = authState.user;

    if (user.role == UserRole.employee) {
      return const Scaffold(
        body: Center(child: Text('Access denied')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFilters(),
            const SizedBox(height: 16),
            _buildReportTypeSelector(),
            const SizedBox(height: 24),
            _buildGenerateButton(user.id),
            const SizedBox(height: 24),
            if (isLoading) const Center(child: CircularProgressIndicator()),
            if (error != null) _buildError(),
            if (!isLoading && error == null) _buildPreview(),
          ],
        ),
      ),
    );
  }

  /* ----------------------------------------------------------
     FILTERS
  ---------------------------------------------------------- */

  Widget _buildFilters() {
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            value: selectedMonth,
            decoration: const InputDecoration(labelText: 'Month'),
            items: List.generate(12, (i) {
              final month = i + 1;
              return DropdownMenuItem(
                value: month,
                child: Text(DateFormat.MMMM().format(DateTime(0, month))),
              );
            }),
            onChanged: (v) => setState(() => selectedMonth = v!),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: DropdownButtonFormField<int>(
            value: selectedYear,
            decoration: const InputDecoration(labelText: 'Year'),
            items: List.generate(6, (i) {
              final year = DateTime.now().year - i;
              return DropdownMenuItem(
                value: year,
                child: Text(year.toString()),
              );
            }),
            onChanged: (v) => setState(() => selectedYear = v!),
          ),
        ),
      ],
    );
  }

  /* ----------------------------------------------------------
     REPORT TYPE
  ---------------------------------------------------------- */

  Widget _buildReportTypeSelector() {
    return SegmentedButton<ReportType>(
      segments: const [
        ButtonSegment(
          value: ReportType.attendance,
          label: Text('Attendance'),
          icon: Icon(Icons.calendar_month),
        ),
        ButtonSegment(
          value: ReportType.task,
          label: Text('Tasks'),
          icon: Icon(Icons.task),
        ),
      ],
      selected: {selectedReportType},
      onSelectionChanged: (value) {
        setState(() => selectedReportType = value.first);
      },
    );
  }

  /* ----------------------------------------------------------
     GENERATE
  ---------------------------------------------------------- */

  Widget _buildGenerateButton(String managerId) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: const Icon(Icons.analytics),
        label: const Text('Generate Report'),
        onPressed: () => _generateReport(managerId),
      ),
    );
  }

  Future<void> _generateReport(String managerId) async {
    setState(() {
      isLoading = true;
      error = null;
      attendanceRows.clear();
      taskRows.clear();
    });

    try {
      final provider = ref.read(reportProvider);

      if (selectedReportType == ReportType.attendance) {
        attendanceRows = await provider.getAttendanceReport(
          managerId: managerId,
          month: selectedMonth,
          year: selectedYear,
        );
      } else {
        taskRows = await provider.getTaskReport(
          managerId: managerId,
          month: selectedMonth,
          year: selectedYear,
        );
      }
    } catch (e) {
      error = e.toString();
    } finally {
      setState(() => isLoading = false);
    }
  }

  /* ----------------------------------------------------------
     PREVIEW
  ---------------------------------------------------------- */

  Widget _buildPreview() {
    if (selectedReportType == ReportType.attendance &&
        attendanceRows.isEmpty) {
      return const Text('No attendance data found.');
    }

    if (selectedReportType == ReportType.task && taskRows.isEmpty) {
      return const Text('No task data found.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Preview',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),

        Text(
          selectedReportType == ReportType.attendance
              ? 'Records: ${attendanceRows.length}'
              : 'Records: ${taskRows.length}',
        ),

        const SizedBox(height: 16),
        _buildDownloadButton(),
        const SizedBox(height: 16),

        _buildSampleTable(),
      ],
    );
  }

  /* ----------------------------------------------------------
     DOWNLOAD
  ---------------------------------------------------------- */

  Widget _buildDownloadButton() {
    return ElevatedButton.icon(
      icon: const Icon(Icons.download),
      label: const Text('Download Excel'),
      onPressed: () async {
        if (selectedReportType == ReportType.attendance) {
          await ExcelReportService.generateAttendanceExcel(
            attendanceRows,
            selectedMonth,
            selectedYear,
          );
        } else {
          await ExcelReportService.generateTaskExcel(
            taskRows,
            selectedMonth,
            selectedYear,
          );
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Excel file downloaded')),
        );
      },
    );
  }

  /* ----------------------------------------------------------
     SAMPLE TABLE (LIMITED ROWS)
  ---------------------------------------------------------- */

  Widget _buildSampleTable() {
    if (selectedReportType == ReportType.attendance) {
      return _attendanceTable();
    }
    return _taskTable();
  }

  Widget _attendanceTable() {
    return DataTable(
      columns: const [
        DataColumn(label: Text('Employee')),
        DataColumn(label: Text('Date')),
        DataColumn(label: Text('Status')),
        DataColumn(label: Text('Hours')),
      ],
      rows: attendanceRows.take(5).map((row) {
        return DataRow(cells: [
          DataCell(Text(row.employeeName)),
          DataCell(Text(DateFormat('dd MMM').format(row.date))),
          DataCell(Text(row.status.displayName)),
          DataCell(
            Text(row.totalHours != null
                ? '${row.totalHours!.inHours}h'
                : '-'),
          ),
        ]);
      }).toList(),
    );
  }

  Widget _taskTable() {
    return DataTable(
      columns: const [
        DataColumn(label: Text('Employee')),
        DataColumn(label: Text('Task')),
        DataColumn(label: Text('Status')),
        DataColumn(label: Text('Hours')),
      ],
      rows: taskRows.take(5).map((row) {
        return DataRow(cells: [
          DataCell(Text(row.employeeName)),
          DataCell(Text(row.taskTitle)),
          DataCell(Text(row.status.displayName)),
          DataCell(Text(row.hoursSpent.toString())),
        ]);
      }).toList(),
    );
  }

  Widget _buildError() {
    return Text(
      error!,
      style: const TextStyle(color: Colors.red),
    );
  }
}
