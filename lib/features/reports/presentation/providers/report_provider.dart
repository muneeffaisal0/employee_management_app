import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../attendance/domain/entities/attendance_record.dart';
import '../../../tasks/domain/entities/task.dart';
import '../../../../shared/models/user.dart';

/* ----------------------------------------------------------
   REPORT MODELS
---------------------------------------------------------- */

class AttendanceReportRow {
  final String employeeId;
  final String employeeName;
  final DateTime date;
  final AttendanceStatus status;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final Duration? totalHours;

  AttendanceReportRow({
    required this.employeeId,
    required this.employeeName,
    required this.date,
    required this.status,
    this.checkIn,
    this.checkOut,
    this.totalHours,
  });
}

class TaskReportRow {
  final String employeeId;
  final String employeeName;
  final String taskTitle;
  final DateTime date;
  final TaskStatus status;
  final DateTime? hoursSpent;

  TaskReportRow({
    required this.employeeId,
    required this.employeeName,
    required this.taskTitle,
    required this.date,
    required this.status,
    required this.hoursSpent,
  });
}

/* ----------------------------------------------------------
   PROVIDER
---------------------------------------------------------- */

final reportProvider =
    Provider<ReportProvider>((ref) => ReportProvider(ref));

class ReportProvider {
  final Ref ref;
  ReportProvider(this.ref);

  /* ----------------------------------------------------------
     ATTENDANCE REPORT
  ---------------------------------------------------------- */

  Future<List<AttendanceReportRow>> getAttendanceReport({
    required String managerId,
    required int month,
    required int year,
  }) async {
    // 1️⃣ Fetch employees reporting to manager
    final employees = await _getEmployeesReportingToManager(managerId);

    final List<AttendanceReportRow> rows = [];

    for (final employee in employees) {
      // 2️⃣ Fetch attendance records for employee
      final records = await _getAttendanceForEmployee(
        employee.id,
        month,
        year,
      );

      for (final record in records) {
        rows.add(
          AttendanceReportRow(
            employeeId: employee.id,
            employeeName: employee.name,
            date: record.date,
            status: record.status,
            checkIn: record.checkInTime,
            checkOut: record.checkOutTime,
            totalHours: record.totalHours,
          ),
        );
      }
    }

    return rows;
  }

  /* ----------------------------------------------------------
     TASK REPORT
  ---------------------------------------------------------- */

  Future<List<TaskReportRow>> getTaskReport({
    required String managerId,
    required int month,
    required int year,
  }) async {
    final employees = await _getEmployeesReportingToManager(managerId);
    final List<TaskReportRow> rows = [];

    for (final employee in employees) {
      final tasks = await _getTasksForEmployee(
        employee.id,
        month,
        year,
      );

      for (final task in tasks) {
        rows.add(
          TaskReportRow(
            employeeId: employee.id,
            employeeName: employee.name,
            taskTitle: task.title,
            date: task.createdAt,
            status: task.status,
            hoursSpent: task.dueDate 
          ),
        );
      }
    }

    return rows;
  }

  /* ----------------------------------------------------------
     DATA ACCESS (REPLACE WITH REPOSITORY / API)
  ---------------------------------------------------------- */

  /// Employees who report to the manager
  Future<List<User>> _getEmployeesReportingToManager(
    String managerId,
  ) async {
    /*
      🔴 REPLACE THIS WITH REAL DATA SOURCE
      Example:
      return ref.read(userRepositoryProvider)
                .getEmployeesByManager(managerId);
    */

    // Mock
    return [
      User(
        id: 'emp1',
        name: 'Arjun',
        role: UserRole.employee,
        managerId: managerId,
        email: 'arjun@example.com',
        createdAt: DateTime.now(),

      ),
      User(
        id: 'emp2',
        name: 'Nikhil',
        role: UserRole.employee,
        managerId: managerId,
        email: 'nikhil@example.com',
        createdAt: DateTime.now(),
      ),
    ];
  }

  /// Attendance records filtered by month & year
  Future<List<AttendanceRecord>> _getAttendanceForEmployee(
    String employeeId,
    int month,
    int year,
  ) async {
    /*
      🔴 Replace with:
      attendanceRepository.getForMonth(employeeId, month, year)
    */

    // Mock example
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0);

    return List.generate(5, (i) {
      final date = start.add(Duration(days: i * 2));
      return AttendanceRecord(
        id: '$employeeId-${date.millisecondsSinceEpoch}',
        userId: employeeId,
        date: date,
        status: AttendanceStatus.present,
        checkInTime: DateTime(date.year, date.month, date.day, 9, 0),
        checkOutTime: DateTime(date.year, date.month, date.day, 18, 0),
        totalHours: const Duration(hours: 9),
      );
    }).where((r) => r.date.isBefore(end)).toList();
  }

  /// Tasks filtered by month & year
  Future<List<Task>> _getTasksForEmployee(
    String employeeId,
    int month,
    int year,
  ) async {
    /*
      🔴 Replace with:
      taskRepository.getForMonth(employeeId, month, year)
    */

    return [
      Task(
        id: 'task1',
        title: 'API Integration',
        description: 'Integrate with payment gateway',
        status: TaskStatus.completed,
        assignedById: 'mgr1',
        assignedByName: 'Manager One',
        assignedToId: employeeId,
        assignedToName: 'Employee One',
        priority: TaskPriority.high,
        createdAt: DateTime(year, month, 10),
      ),
      Task(
        id: 'task2',
        title: 'Bug Fixing',
        description: 'Fix reported bugs from QA',
        status: TaskStatus.inProgress,
        assignedById: 'mgr1',
        assignedByName: 'Manager One',
        assignedToId: employeeId,
        assignedToName: 'Employee One',
        priority: TaskPriority.medium,
        createdAt: DateTime(year, month, 15),
      ),
    ];
  }
}
