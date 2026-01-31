import 'dart:io';

import 'package:employee_management_app/features/attendance/domain/entities/attendance_record.dart';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../presentation/providers/report_provider.dart';

class ExcelReportService {
  /* ----------------------------------------------------------
     ATTENDANCE REPORT EXCEL
  ---------------------------------------------------------- */

  static Future<File> generateAttendanceExcel(
    List<AttendanceReportRow> rows,
    int month,
    int year,
  ) async {
    final excel = Excel.createExcel();
    final Sheet sheet = excel['Attendance Report'];

    // Remove default sheet
    if (excel.tables.keys.length > 1) {
      excel.delete('Sheet1');
    }

    _addAttendanceHeader(sheet);

    for (final row in rows) {
      sheet.appendRow([
        row.employeeId,
        row.employeeName,
        DateFormat('yyyy-MM-dd').format(row.date),
        row.status.displayName,
        row.checkIn != null
            ? DateFormat('HH:mm').format(row.checkIn!)
            : '',
        row.checkOut != null
            ? DateFormat('HH:mm').format(row.checkOut!)
            : '',
        row.totalHours != null
            ? _formatDuration(row.totalHours!)
            : '',
      ]);
    }

    _autoFitColumns(sheet);

    final file = await _saveExcel(
      excel,
      'attendance_report_${month}_$year.xlsx',
    );

    return file;
  }

  /* ----------------------------------------------------------
     TASK REPORT EXCEL
  ---------------------------------------------------------- */

  static Future<File> generateTaskExcel(
    List<TaskReportRow> rows,
    int month,
    int year,
  ) async {
    final excel = Excel.createExcel();
    final Sheet sheet = excel['Task Report'];

    if (excel.tables.keys.length > 1) {
      excel.delete('Sheet1');
    }

    _addTaskHeader(sheet);

    for (final row in rows) {
      sheet.appendRow([
        row.employeeId,
        row.employeeName,
        row.taskTitle,
        DateFormat('yyyy-MM-dd').format(row.date),
        row.status,
        row.hoursSpent,
      ]);
    }

    _autoFitColumns(sheet);

    final file = await _saveExcel(
      excel,
      'task_report_${month}_$year.xlsx',
    );

    return file;
  }

  /* ----------------------------------------------------------
     HEADERS
  ---------------------------------------------------------- */

  static void _addAttendanceHeader(Sheet sheet) {
    final headerStyle = _headerStyle();

    final headerRow = [
      'Employee ID',
      'Employee Name',
      'Date',
      'Status',
      'Check In',
      'Check Out',
      'Total Hours',
    ];

    sheet.appendRow(headerRow);

    for (int col = 0; col < headerRow.length; col++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
          .cellStyle = headerStyle;
    }
  }

  static void _addTaskHeader(Sheet sheet) {
    final headerStyle = _headerStyle();

    final headerRow = [
      'Employee ID',
      'Employee Name',
      'Task Title',
      'Date',
      'Status',
      'Hours Spent',
    ];

    sheet.appendRow(headerRow);

    for (int col = 0; col < headerRow.length; col++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
          .cellStyle = headerStyle;
    }
  }

  /* ----------------------------------------------------------
     STYLES
  ---------------------------------------------------------- */

  static CellStyle _headerStyle() {
    return CellStyle(
      bold: true,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: '#E0E0E0',
    );
  }

  /* ----------------------------------------------------------
     HELPERS
  ---------------------------------------------------------- */

  static String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes % 60;
    return '${hours}h ${minutes}m';
  }

  static void _autoFitColumns(Sheet sheet) {
    for (int col = 0; col < sheet.maxCols; col++) {
      sheet.setColAutoFit(col);
    }
  }

  static Future<File> _saveExcel(
    Excel excel,
    String fileName,
  ) async {
    final directory = await getApplicationDocumentsDirectory();

    final path = '${directory.path}/$fileName';
    final file = File(path);

    final bytes = excel.encode();
    if (bytes == null) {
      throw Exception('Failed to generate Excel file');
    }

    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
