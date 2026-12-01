/// A row in the "absent students today" list
/// (`GET /student/v1/absent-students` → `TodaysAbsentees`).
class AbsentStudent {
  final String studentId;
  final String studentName;
  final String className;

  const AbsentStudent({
    required this.studentId,
    required this.studentName,
    required this.className,
  });

  factory AbsentStudent.fromJson(Map<String, dynamic> j) => AbsentStudent(
    studentId: (j['studentId'] ?? '').toString(),
    studentName: (j['studentName'] ?? j['fullName'] ?? '').toString(),
    // The backend sends the class as `studentGrade`.
    className:
        (j['studentGrade'] ?? j['className'] ?? j['levelName'] ?? '').toString(),
  );
}

/// A recent fees transaction row.
class FeesTransaction {
  final String studentName;
  final String amount;
  final String date;

  const FeesTransaction({
    required this.studentName,
    required this.amount,
    required this.date,
  });

  factory FeesTransaction.fromJson(Map<String, dynamic> j) => FeesTransaction(
    studentName: (j['studentName'] ?? j['payerName'] ?? '').toString(),
    amount: (j['amount'] ?? j['amountPaid'] ?? '').toString(),
    date: (j['date'] ?? j['paidAt'] ?? j['createdAt'] ?? '').toString(),
  );
}

/// A recent system/audit log row.
class RecentLog {
  final String action;
  final String createdBy;
  final String date;

  const RecentLog({
    required this.action,
    required this.createdBy,
    required this.date,
  });

  factory RecentLog.fromJson(Map<String, dynamic> j) => RecentLog(
    action: (j['action'] ?? j['message'] ?? j['description'] ?? '').toString(),
    createdBy: (j['createdBy'] ?? j['actor'] ?? '').toString(),
    date: (j['date'] ?? j['time'] ?? j['createdAt'] ?? '').toString(),
  );
}

/// One class's fees for the current term (`GET /finance/v1/class-summary-fees`).
/// The backend sends every figure as a string (e.g. `"1250.0"`); students
/// counts ACTIVE students only, the ones who are billed.
class ClassFeesSummary {
  final String className;
  final int students;
  final double expected;
  final double paid;
  final double outstanding;

  const ClassFeesSummary({
    required this.className,
    required this.students,
    required this.expected,
    required this.paid,
    required this.outstanding,
  });

  /// Share of the expected fees collected, 0–1 (0 when nothing is expected).
  double get collectedRatio =>
      expected > 0 ? (paid / expected).clamp(0.0, 1.0).toDouble() : 0.0;

  static double _amount(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse('${v ?? ''}'.trim()) ?? 0.0;

  factory ClassFeesSummary.fromJson(Map<String, dynamic> j) => ClassFeesSummary(
        className: (j['className'] ?? '').toString(),
        students: _amount(j['totalStudents']).round(),
        expected: _amount(j['expectedFees']),
        paid: _amount(j['amountPaid']),
        outstanding: _amount(j['outStandingFees']),
      );
}

class ClassInfo {
  final String className;
  final int classSize;

  const ClassInfo({
    required this.className,
    required this.classSize,
  });

  factory ClassInfo.fromJson(Map<String, dynamic> j) => ClassInfo(
    className: (j['className']).toString(),
    classSize: (j['classSize'] as num).toInt(),
  );
}

/// The full set of dashboard data for a role. Any field may be null when the
/// role doesn't surface that stat (e.g. teaching staff don't see fees).
class DashboardData {
  final int? totalStudents;
  final int? totalClassStudents;
  final String? className;
  final int? totalStaff;
  final int? totalTeachingStaff;
  final double? totalFees;
  final double? feesPaid;
  final double? totalExpenses;
  final List<AbsentStudent> absentStudents;
  final List<FeesTransaction> recentTransactions;
  final List<RecentLog> recentLogs;

  /// Principal only: fees per class for the current term.
  final List<ClassFeesSummary> classFees;

  /// Why [classFees] is empty, when the backend said (e.g. no current term).
  final String? classFeesNote;

  const DashboardData({
    this.totalStudents,
    this.totalClassStudents,
    this.className,
    this.totalStaff,
    this.totalTeachingStaff,
    this.totalFees,
    this.feesPaid,
    this.totalExpenses,
    this.absentStudents = const [],
    this.recentTransactions = const [],
    this.recentLogs = const [],
    this.classFees = const [],
    this.classFeesNote,
  });
}
