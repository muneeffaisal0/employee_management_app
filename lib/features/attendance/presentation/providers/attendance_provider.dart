import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import '../../domain/entities/attendance_record.dart';
import 'package:employee_management_app/core/services/user_service.dart';
import '../../../../core/services/attendance_service.dart';

class AttendanceState {
  final List<AttendanceRecord> records;
  final bool isLoading;
  final String? error;

  const AttendanceState({
    this.records = const [],
    this.isLoading = false,
    this.error,
  });

  AttendanceState copyWith({
    List<AttendanceRecord>? records,
    bool? isLoading,
    String? error,
  }) {
    return AttendanceState(
      records: records ?? this.records,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class AttendanceNotifier extends StateNotifier<AttendanceState> {
  final AttendanceService _attendanceService;
  final UserService _userService = UserService();
  SharedPreferences? _prefs; // Keep for offline support
  final String _storageKey = 'attendance_records';

  AttendanceNotifier()
      : _attendanceService = AttendanceService(),
        super(const AttendanceState()) {
    _initializePrefs();
  }

  Future<void> _initializePrefs() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (e) {
      print('SharedPreferences not available: $e');
    }
    await _loadRecords();
  }

  //  Future<String> _getUserName(String userId) async {
  //   try {
  //     final user = await _userService.getUser(userId);
  //     if (user != null) {
  //       // Update last login
  //       print('User name: ${user.name}');
  //       return user.name;
  //     } else {
  //       state = state.copyWith(error: 'User data not found: $userId');
  //     }
  //   } catch (e) {
  //     state = state.copyWith(error: 'User data not found: $userId');
  //   }
  // }


  Future<String> getUserName(String userId) async {
  try {
    final user = await _userService.getUser(userId);

    if (user != null) {
      print('User name: ${user.name}');
      return user.name;
    } else {
      throw Exception('User data not found: $userId');
    }
  } catch (e) {
    state = state.copyWith(error: 'User data not found: $userId');
    rethrow;
  }
}


  Future<void> _loadRecords() async {
    state = state.copyWith(isLoading: true);
    try {
      // Try to load from local storage first for immediate UI update
      if (_prefs != null) {
        final recordsJson = _prefs!.getStringList(_storageKey) ?? [];
        if (recordsJson.isNotEmpty) {
          final records = recordsJson
              .map((json) => AttendanceRecord.fromJson(jsonDecode(json)))
              .toList();
          state = state.copyWith(records: records);
        }
      }

      // Load from Firebase and sync
      try {
        final firebaseRecords = await _attendanceService.getAllAttendanceRecords();
        if (firebaseRecords.isNotEmpty) {
          state = state.copyWith(records: firebaseRecords);
          // Save to local storage for offline access
          await _saveRecords();
        }
      } catch (firebaseError) {
        print('Failed to load from Firebase: $firebaseError');
        // Continue with local data if Firebase fails
      }
    } catch (e) {
      state = state.copyWith(error: 'Failed to load attendance records: $e');
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> _saveRecords() async {
    try {
      if (_prefs != null) {
        final recordsJson = state.records
            .map((record) => jsonEncode(record.toJson()))
            .toList();
        await _prefs!.setStringList(_storageKey, recordsJson);
      }
    } catch (e) {
      state = state.copyWith(error: 'Failed to save attendance records: $e');
    }
  }

  Future<void> markAttendance({
    required String userId,
    required AttendanceStatus status,
    DateTime? checkInTime,
    DateTime? checkOutTime,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);

      // Check if record already exists for today
      final existingRecordIndex = state.records.indexWhere(
        (record) => record.userId == userId &&
                   record.date.year == todayDate.year &&
                   record.date.month == todayDate.month &&
                   record.date.day == todayDate.day,
      );

      AttendanceRecord record;
      if (existingRecordIndex != -1) {
        // Update existing record
        final existingRecord = state.records[existingRecordIndex];
        record = existingRecord.copyWith(
          checkInTime: checkInTime ?? existingRecord.checkInTime,
          checkOutTime: checkOutTime ?? existingRecord.checkOutTime,
          status: status,
          totalHours: checkOutTime != null && checkInTime != null
              ? checkOutTime.difference(checkInTime)
              : existingRecord.totalHours,
        );

        // Update in Firebase
        await _attendanceService.updateAttendanceRecord(record.id, {
          'checkInTime': record.checkInTime?.toIso8601String(),
          'checkOutTime': record.checkOutTime?.toIso8601String(),
          'status': record.status.name,
          'totalHours': record.totalHours?.inMinutes,
        });

        final updatedRecords = List<AttendanceRecord>.from(state.records);
        updatedRecords[existingRecordIndex] = record;
        state = state.copyWith(records: updatedRecords);
      } else {
        // Create new record
        record = AttendanceRecord(
          id: '${userId}_${todayDate.millisecondsSinceEpoch}',
          userId: userId,
          date: todayDate,
          checkInTime: checkInTime,
          checkOutTime: checkOutTime,
          status: status,
          totalHours: checkOutTime != null && checkInTime != null
              ? checkOutTime.difference(checkInTime)
              : null,
        );

        // Save to Firebase
        await _attendanceService.createAttendanceRecord(record);

        state = state.copyWith(records: [...state.records, record]);
      }

      await _saveRecords(); // Keep local storage for offline support
    } catch (e) {
      state = state.copyWith(error: 'Failed to mark attendance: $e');
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> requestRegularization({
    required String recordId,
    required String reason,
    DateTime? requestedCheckInTime,
    DateTime? requestedCheckOutTime,
    DateTime? selectedDate,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final recordIndex = state.records.indexWhere((r) => r.id == recordId);
      AttendanceRecord recordToUpdate;

      if (recordIndex == -1) {
        // Create new record if it doesn't exist
        recordToUpdate = AttendanceRecord(
          id: recordId,
          userId: recordId.split('_')[0], // Extract userId from recordId
          date: selectedDate ?? DateTime.now(),
          status: AttendanceStatus.pending,
          regularizationReason: reason,
          regularizationRequestedAt: DateTime.now(),
          requestedCheckInTime: requestedCheckInTime,
          requestedCheckOutTime: requestedCheckOutTime,
        );

        // Add to local state
        state = state.copyWith(records: [...state.records, recordToUpdate]);
      } else {
        // Update existing record
        recordToUpdate = state.records[recordIndex].copyWith(
          regularizationReason: reason,
          regularizationRequestedAt: DateTime.now(),
          status: AttendanceStatus.pending,
          requestedCheckInTime: requestedCheckInTime,
          requestedCheckOutTime: requestedCheckOutTime,
        );

        final updatedRecords = List<AttendanceRecord>.from(state.records);
        updatedRecords[recordIndex] = recordToUpdate;
        state = state.copyWith(records: updatedRecords);
      }

      // Update in Firebase
      final updateData = {
        'id': recordToUpdate.id,
        'userId': recordToUpdate.userId,
        'date': (selectedDate ?? recordToUpdate.date).toIso8601String(),
        'status': AttendanceStatus.pending.name,
        'regularizationReason': reason,
        'regularizationRequestedAt': DateTime.now().toIso8601String(),
        'requestedCheckInTime': requestedCheckInTime?.toIso8601String(),
        'requestedCheckOutTime': requestedCheckOutTime?.toIso8601String(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'checkInTime': null,
        'checkOutTime': null,
        'regularizationComment': null,
        'regularizationApprovedAt': null,
        'approvedBy': null ,
        'totalHours': null,
      };

      print('Saving regularization data: $updateData');
      await _attendanceService.updateAttendanceRecord(recordId, updateData);
      print('Regularization request saved successfully');

      await _saveRecords(); // Keep local storage for offline support
    } catch (e) {
      state = state.copyWith(error: 'Failed to request regularization: $e');
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> approveRegularization({
    required String recordId,
    required String approvedBy,
    required AttendanceStatus newStatus,
    String? comment,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final recordIndex = state.records.indexWhere((r) => r.id == recordId);
      if (recordIndex == -1) {
        throw Exception('Attendance record not found');
      }

      final originalRecord = state.records[recordIndex];

      // Use requested times if available, otherwise keep existing times
      final checkInTime = originalRecord.requestedCheckInTime ?? originalRecord.checkInTime;
      final checkOutTime = originalRecord.requestedCheckOutTime ?? originalRecord.checkOutTime;

      // Calculate total hours if both times are available
      Duration? totalHours;
      if (checkInTime != null && checkOutTime != null) {
        totalHours = checkOutTime.difference(checkInTime);
      }

      final updatedRecord = originalRecord.copyWith(
        checkInTime: checkInTime,
        checkOutTime: checkOutTime,
        regularizationComment: comment,
        regularizationApprovedAt: DateTime.now(),
        approvedBy: approvedBy,
        status: newStatus,
        totalHours: totalHours,
      );

      // Update in Firebase
      await _attendanceService.updateAttendanceRecord(recordId, {
        'checkInTime': checkInTime?.toIso8601String(),
        'checkOutTime': checkOutTime?.toIso8601String(),
        'regularizationComment': comment,
        'regularizationApprovedAt': DateTime.now().toIso8601String(),
        'approvedBy': approvedBy,
        'status': newStatus.name,
        'totalHours': totalHours?.inMinutes,
      });

      final updatedRecords = List<AttendanceRecord>.from(state.records);
      updatedRecords[recordIndex] = updatedRecord;
      state = state.copyWith(records: updatedRecords);

      await _saveRecords(); // Keep local storage for offline support
    } catch (e) {
      state = state.copyWith(error: 'Failed to approve regularization: $e');
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  List<AttendanceRecord> getRecordsForUser(String userId) {
    return state.records.where((record) => record.userId == userId).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  List<AttendanceRecord> getRecordsForDateRange(
    String userId,
    DateTime startDate,
    DateTime endDate,
  ) {
    return state.records.where((record) {
      return record.userId == userId &&
             record.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
             record.date.isBefore(endDate.add(const Duration(days: 1)));
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<List<AttendanceRecord>> getPendingRegularizations({String? managerId}) async {
    try {
      return await _attendanceService.getPendingRegularizationRequests(managerId: managerId);
    } catch (e) {
      print('Error getting pending regularizations: $e');
      // Fallback to local data
      return state.records.where((record) =>
        record.isRegularizationRequested && !record.isRegularizationApproved
      ).toList()
        ..sort((a, b) => b.regularizationRequestedAt!.compareTo(a.regularizationRequestedAt!));
    }
  }

  AttendanceRecord? getTodayRecord(String userId) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    return state.records.cast<AttendanceRecord?>().firstWhere(
      (record) => record?.userId == userId &&
                 record?.date.year == todayDate.year &&
                 record?.date.month == todayDate.month &&
                 record?.date.day == todayDate.day,
      orElse: () => null,
    );
  }

  AttendanceRecord? getRecordForDate(String userId, DateTime date) {
    final targetDate = DateTime(date.year, date.month, date.day);
    return state.records.cast<AttendanceRecord?>().firstWhere(
      (record) => record?.userId == userId &&
                 record?.date.year == targetDate.year &&
                 record?.date.month == targetDate.month &&
                 record?.date.day == targetDate.day,
      orElse: () => null,
    );
  }

  Map<String, dynamic> getAttendanceStats(String userId, {DateTime? month}) {
    final targetMonth = month ?? DateTime.now();
    final startOfMonth = DateTime(targetMonth.year, targetMonth.month, 1);
    final endOfMonth = DateTime(targetMonth.year, targetMonth.month + 1, 0);

    final monthRecords = getRecordsForDateRange(userId, startOfMonth, endOfMonth);

    final totalDays = endOfMonth.day;
    final presentDays = monthRecords.where((r) => r.status == AttendanceStatus.present).length;
    final absentDays = monthRecords.where((r) => r.status == AttendanceStatus.absent).length;
    final lateDays = monthRecords.where((r) => r.status == AttendanceStatus.late).length;
    final halfDays = monthRecords.where((r) => r.status == AttendanceStatus.halfDay).length;

    final totalHours = monthRecords
        .where((r) => r.totalHours != null)
        .fold<Duration>(Duration.zero, (sum, r) => sum + r.totalHours!);

    return {
      'totalDays': totalDays,
      'presentDays': presentDays,
      'absentDays': absentDays,
      'lateDays': lateDays,
      'halfDays': halfDays,
      'totalHours': totalHours,
      'averageHoursPerDay': presentDays > 0 ? totalHours.inMinutes / presentDays / 60 : 0,
    };
  }
}

final attendanceProvider = StateNotifierProvider<AttendanceNotifier, AttendanceState>((ref) {
  return AttendanceNotifier();
});