import 'absent_student.dart';
import 'class_fees_summary.dart';
import 'fees_transaction.dart';
import 'recent_log.dart';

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
