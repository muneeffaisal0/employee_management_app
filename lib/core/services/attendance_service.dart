import 'package:cloud_firestore/cloud_firestore.dart';
import '../../features/attendance/domain/entities/attendance_record.dart';
import '../services/firebase_service.dart';
import '../services/user_service.dart';

class AttendanceService {
  final FirebaseService _firebase = FirebaseService();

  Future<void> createAttendanceRecord(AttendanceRecord record) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, attendance record creation skipped');
      return;
    }

    final recordData = {
      'id': record.id,
      'userId': record.userId,
      'date': record.date.toIso8601String(),
      'checkInTime': record.checkInTime?.toIso8601String(),
      'checkOutTime': record.checkOutTime?.toIso8601String(),
      'status': record.status.name,
      'regularizationReason': record.regularizationReason,
      'regularizationComment': record.regularizationComment,
      'regularizationRequestedAt': record.regularizationRequestedAt?.toIso8601String(),
      'regularizationApprovedAt': record.regularizationApprovedAt?.toIso8601String(),
      'approvedBy': record.approvedBy,
      'totalHours': record.totalHours?.inMinutes,
      'requestedCheckInTime': record.requestedCheckInTime?.toIso8601String(),
      'requestedCheckOutTime': record.requestedCheckOutTime?.toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _firebase.setDocument('attendance', record.id, recordData);
  }

  Future<void> updateAttendanceRecord(String recordId, Map<String, dynamic> updates) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, attendance record update skipped');
      return;
    }

    updates['updatedAt'] = FieldValue.serverTimestamp();
    await _firebase.setDocument('attendance', recordId, updates, merge: true);
  }

  Future<AttendanceRecord?> getAttendanceRecord(String recordId) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, returning null');
      return null;
    }

    try {
      final doc = await _firebase.getDocument('attendance', recordId);
      if (doc.exists && doc.data() != null) {
        return _attendanceFromFirestore(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error getting attendance record: $e');
      return null;
    }
  }

  Future<List<AttendanceRecord>> getUserAttendanceRecords(
    String userId, {
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
  }) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, returning empty list');
      return [];
    }

    try {
      Query<Map<String, dynamic>> query = _firebase.attendance
          .where('userId', isEqualTo: userId)
          .orderBy('date', descending: true);

      if (startDate != null) {
        query = query.where('date', isGreaterThanOrEqualTo: startDate.toIso8601String());
      }

      if (endDate != null) {
        query = query.where('date', isLessThanOrEqualTo: endDate.toIso8601String());
      }

      if (limit != null) {
        query = query.limit(limit);
      }

      final snapshot = await _firebase.getCollection('attendance', query: query);
      return snapshot.docs
          .map((doc) => _attendanceFromFirestore(doc.data()))
          .where((record) => record != null)
          .cast<AttendanceRecord>()
          .toList();
    } catch (e) {
      print('Error getting user attendance records: $e');
      return [];
    }
  }

  Future<List<AttendanceRecord>> getPendingRegularizationRequests({String? managerId}) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, returning empty list');
      return [];
    }

    try {
      print('Fetching pending regularization requests for manager: $managerId');

      // Get all attendance records and filter client-side for pending regularizations
      // This is more reliable than complex Firestore queries
      final query = _firebase.attendance
          .orderBy('date', descending: true)
          .limit(100); // Limit to avoid performance issues

      final snapshot = await _firebase.getCollection('attendance', query: query);
      final allRecords = snapshot.docs
          .map((doc) => _attendanceFromFirestore(doc.data()))
          .where((record) => record != null)
          .cast<AttendanceRecord>()
          .toList();

      print('Found ${allRecords.length} total valid attendance records');

      // Filter for pending regularization requests
      final pendingRequests = allRecords.where((record) =>
        record.regularizationRequestedAt != null &&
        record.regularizationApprovedAt == null
      ).toList();

      print('Found ${pendingRequests.length} pending regularization requests');

      // If managerId is provided, filter by manager relationship
      List<AttendanceRecord> filteredRecords = pendingRequests;
      if (managerId != null) {
        // Get users who report directly to this manager
        final userService = UserService();
        final directReports = await userService.getUsersByManager(managerId);
        final directReportIds = directReports.map((user) => user.id).toSet();

        // Filter requests to only include those from direct reports
        filteredRecords = pendingRequests.where((record) =>
          directReportIds.contains(record.userId)
        ).toList();

        print('Filtered to ${filteredRecords.length} requests for manager $managerId (direct reports: ${directReportIds.length})');
      }

      return filteredRecords;
    } catch (e) {
      print('Error getting pending regularization requests: $e');
      return [];
    }
  }

  Future<List<AttendanceRecord>> getAllAttendanceRecords({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, returning empty list');
      return [];
    }
    try {
      Query<Map<String, dynamic>> query = _firebase.attendance
          .orderBy('date', descending: true);

      if (startDate != null) {
        query = query.where('date', isGreaterThanOrEqualTo: startDate.toIso8601String());
      }

      if (endDate != null) {
        query = query.where('date', isLessThanOrEqualTo: endDate.toIso8601String());
      }

      final snapshot = await _firebase.getCollection('attendance', query: query);
      return snapshot.docs
          .map((doc) => _attendanceFromFirestore(doc.data()))
          .where((record) => record != null)
          .cast<AttendanceRecord>()
          .toList();
    } catch (e) {
      print('Error getting all attendance records: $e');
      return [];
    }
  }

  Stream<List<AttendanceRecord>> getAttendanceStream(String userId) {
    final query = _firebase.attendance
        .where('userId', isEqualTo: userId)
        .orderBy('date', descending: true)
        .limit(30); // Last 30 records

    return _firebase.getCollectionStream('attendance', query: query).map(
      (snapshot) => snapshot.docs
          .map((doc) => _attendanceFromFirestore(doc.data()))
          .where((record) => record != null)
          .cast<AttendanceRecord>()
          .toList(),
    );
  }

  Stream<List<AttendanceRecord>> getPendingRequestsStream() {
    final query = _firebase.attendance
        .where('regularizationRequestedAt', isNotEqualTo: null)
        .where('regularizationApprovedAt', isEqualTo: null)
        .orderBy('regularizationRequestedAt', descending: true);

    return _firebase.getCollectionStream('attendance', query: query).map(
      (snapshot) => snapshot.docs
          .map((doc) => _attendanceFromFirestore(doc.data()))
          .where((record) => record != null)
          .cast<AttendanceRecord>()
          .toList(),
    );
  }

  Future<Map<String, dynamic>> getAttendanceStats(
    String userId,
    DateTime month,
  ) async {
    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0);

    final records = await getUserAttendanceRecords(
      userId,
      startDate: startOfMonth,
      endDate: endOfMonth,
    );

    final totalDays = endOfMonth.day;
    final presentDays = records.where((r) => r.status == AttendanceStatus.present).length;
    final absentDays = records.where((r) => r.status == AttendanceStatus.absent).length;
    final lateDays = records.where((r) => r.status == AttendanceStatus.late).length;
    final halfDays = records.where((r) => r.status == AttendanceStatus.halfDay).length;

    final totalHours = records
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

  AttendanceRecord? _attendanceFromFirestore(Map<String, dynamic> data) {
    // Skip records with missing required fields
    if (data['id'] == null || data['userId'] == null || data['date'] == null) {
      print('Skipping attendance record with missing required fields: ${data['id']}');
      return null;
    }

    try {
      return AttendanceRecord(
        id: data['id'] as String,
        userId: data['userId'] as String,
        date: DateTime.parse(data['date'] as String),
      checkInTime: data['checkInTime'] != null
          ? DateTime.parse(data['checkInTime'] as String)
          : null,
      checkOutTime: data['checkOutTime'] != null
          ? DateTime.parse(data['checkOutTime'] as String)
          : null,
      status: AttendanceStatus.values.firstWhere(
        (status) => status.name == data['status'],
        orElse: () => AttendanceStatus.absent,
      ),
      regularizationReason: data['regularizationReason'] as String?,
      regularizationComment: data['regularizationComment'] as String?,
      regularizationRequestedAt: data['regularizationRequestedAt'] != null
          ? DateTime.parse(data['regularizationRequestedAt'] as String)
          : null,
      regularizationApprovedAt: data['regularizationApprovedAt'] != null
          ? DateTime.parse(data['regularizationApprovedAt'] as String)
          : null,
      approvedBy: data['approvedBy'] as String?,
      totalHours: data['totalHours'] != null
          ? Duration(minutes: data['totalHours'] as int)
          : null,
      requestedCheckInTime: data['requestedCheckInTime'] != null
          ? DateTime.parse(data['requestedCheckInTime'] as String)
          : null,
      requestedCheckOutTime: data['requestedCheckOutTime'] != null
          ? DateTime.parse(data['requestedCheckOutTime'] as String)
          : null,
      );
    } catch (e) {
      print('Error parsing attendance record ${data['id']}: $e');
      return null;
    }
  }
}