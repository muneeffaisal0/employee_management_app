import 'dart:ui';

enum AttendanceStatus {
  present,
  absent,
  late,
  halfDay,
  pending, // For regularization requests
}

extension AttendanceStatusExtension on AttendanceStatus {
  String get displayName {
    switch (this) {
      case AttendanceStatus.present:
        return 'Present';
      case AttendanceStatus.absent:
        return 'Absent';
      case AttendanceStatus.late:
        return 'Late';
      case AttendanceStatus.halfDay:
        return 'Half Day';
      case AttendanceStatus.pending:
        return 'Pending Approval';
    }
  }

  Color get color {
    switch (this) {
      case AttendanceStatus.present:
        return const Color(0xFF4CAF50); // Green
      case AttendanceStatus.absent:
        return const Color(0xFFF44336); // Red
      case AttendanceStatus.late:
        return const Color(0xFFFF9800); // Orange
      case AttendanceStatus.halfDay:
        return const Color(0xFFFFEB3B); // Yellow
      case AttendanceStatus.pending:
        return const Color(0xFF2196F3); // Blue
    }
  }
}

class AttendanceRecord {
  final String id;
  final String userId;
  final DateTime date;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final AttendanceStatus status;
  final String? regularizationReason;
  final String? regularizationComment;
  final DateTime? regularizationRequestedAt;
  final DateTime? regularizationApprovedAt;
  final String? approvedBy;
  final Duration? totalHours;
  final DateTime? requestedCheckInTime;
  final DateTime? requestedCheckOutTime;

  const AttendanceRecord({
    required this.id,
    required this.userId,
    required this.date,
    this.checkInTime,
    this.checkOutTime,
    required this.status,
    this.regularizationReason,
    this.regularizationComment,
    this.regularizationRequestedAt,
    this.regularizationApprovedAt,
    this.approvedBy,
    this.totalHours,
    this.requestedCheckInTime,
    this.requestedCheckOutTime,
  });

  AttendanceRecord copyWith({
    String? id,
    String? userId,
    DateTime? date,
    DateTime? checkInTime,
    DateTime? checkOutTime,
    AttendanceStatus? status,
    String? regularizationReason,
    String? regularizationComment,
    DateTime? regularizationRequestedAt,
    DateTime? regularizationApprovedAt,
    String? approvedBy,
    Duration? totalHours,
    DateTime? requestedCheckInTime,
    DateTime? requestedCheckOutTime,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      date: date ?? this.date,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      status: status ?? this.status,
      regularizationReason: regularizationReason ?? this.regularizationReason,
      regularizationComment: regularizationComment ?? this.regularizationComment,
      regularizationRequestedAt: regularizationRequestedAt ?? this.regularizationRequestedAt,
      regularizationApprovedAt: regularizationApprovedAt ?? this.regularizationApprovedAt,
      approvedBy: approvedBy ?? this.approvedBy,
      totalHours: totalHours ?? this.totalHours,
      requestedCheckInTime: requestedCheckInTime ?? this.requestedCheckInTime,
      requestedCheckOutTime: requestedCheckOutTime ?? this.requestedCheckOutTime,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'date': date.toIso8601String(),
      'checkInTime': checkInTime?.toIso8601String(),
      'checkOutTime': checkOutTime?.toIso8601String(),
      'status': status.name,
      'regularizationReason': regularizationReason,
      'regularizationComment': regularizationComment,
      'regularizationRequestedAt': regularizationRequestedAt?.toIso8601String(),
      'regularizationApprovedAt': regularizationApprovedAt?.toIso8601String(),
      'approvedBy': approvedBy,
      'totalHours': totalHours?.inMinutes,
      'requestedCheckInTime': requestedCheckInTime?.toIso8601String(),
      'requestedCheckOutTime': requestedCheckOutTime?.toIso8601String(),
    };
  }

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'] as String,
      userId: json['userId'] as String,
      date: DateTime.parse(json['date'] as String),
      checkInTime: json['checkInTime'] != null
          ? DateTime.parse(json['checkInTime'] as String)
          : null,
      checkOutTime: json['checkOutTime'] != null
          ? DateTime.parse(json['checkOutTime'] as String)
          : null,
      status: AttendanceStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => AttendanceStatus.absent,
      ),
      regularizationReason: json['regularizationReason'] as String?,
      regularizationComment: json['regularizationComment'] as String?,
      regularizationRequestedAt: json['regularizationRequestedAt'] != null
          ? DateTime.parse(json['regularizationRequestedAt'] as String)
          : null,
      regularizationApprovedAt: json['regularizationApprovedAt'] != null
          ? DateTime.parse(json['regularizationApprovedAt'] as String)
          : null,
      approvedBy: json['approvedBy'] as String?,
      totalHours: json['totalHours'] != null
          ? Duration(minutes: json['totalHours'] as int)
          : null,
      requestedCheckInTime: json['requestedCheckInTime'] != null
          ? DateTime.parse(json['requestedCheckInTime'] as String)
          : null,
      requestedCheckOutTime: json['requestedCheckOutTime'] != null
          ? DateTime.parse(json['requestedCheckOutTime'] as String)
          : null,
    );
  }

  bool get isRegularizationRequested => regularizationRequestedAt != null;
  bool get isRegularizationApproved => regularizationApprovedAt != null;

  @override
  String toString() {
    return 'AttendanceRecord(id: $id, userId: $userId, date: $date, status: ${status.displayName})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AttendanceRecord && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}