import '../../../core/api/api_client.dart';
import '../../../core/api/api_config.dart';
import '../../../core/navigation/nav_item.dart';
import 'dashboard_models.dart';

class DashboardRepository {
  final ApiClient _api;

  DashboardRepository(this._api);

  /// The backend's message for the first call in the current [load] that
  /// failed for a reason other than "nothing yet" (404).
  String? _firstError;

  Future<DashboardData> load(AppRole role) async {
    _firstError = null;
    final data = await switch (role) {
      AppRole.principal => _principal(),
      AppRole.administrator => _admin(),
      AppRole.accountant => _finance(),
      AppRole.teachingStaff => _staff(),
    };
    return _firstError == null ? data : data.withLoadError(_firstError);
  }

  /// A failed figure shows "—". A 404 means "nothing yet" and isn't an
  /// error; anything else is remembered so the screen can say why.
  void _remember(ApiException e) {
    if (e.statusCode != 404) _firstError ??= e.message;
  }

  // ---- Role bundles -------------------------------------------------------

  Future<DashboardData> _principal() async {
    final counts = await Future.wait([
      _count(Endpoints.totalStudents),
      _count(Endpoints.totalStaff),
      _count(Endpoints.totalTeachingStaff),
    ]);
    final money = await Future.wait([
      _money(Endpoints.totalFees),
      _money(Endpoints.feesPaid),
      _money(Endpoints.totalExpenses),
    ]);
    // The principal's overview includes today's absentees and fees per class
    // (both mirror the JavaFX principal dashboard).
    final absent = await _absentStudents();
    final classFees = await _classFees();
    return DashboardData(
      totalStudents: counts[0],
      totalStaff: counts[1],
      totalTeachingStaff: counts[2],
      totalFees: money[0],
      feesPaid: money[1],
      totalExpenses: money[2],
      absentStudents: absent,
      classFees: classFees.rows,
      classFeesNote: classFees.note,
    );
  }

  Future<DashboardData> _admin() async {
    final counts = await Future.wait([
      _count(Endpoints.totalStudents),
      _count(Endpoints.totalStaff),
      _count(Endpoints.totalTeachingStaff),
    ]);
    final logs = await _recentLogs();
    return DashboardData(
      totalStudents: counts[0],
      totalStaff: counts[1],
      totalTeachingStaff: counts[2],
      recentLogs: logs,
    );
  }

  Future<DashboardData> _finance() async {
    final money = await Future.wait([
      _money(Endpoints.totalFees),
      _money(Endpoints.feesPaid),
      _money(Endpoints.totalExpenses),
    ]);
    final txns = await _recentTransactions();
    return DashboardData(
      totalFees: money[0],
      feesPaid: money[1],
      totalExpenses: money[2],
      recentTransactions: txns,
    );
  }

  Future<DashboardData> _staff() async {
    try {
      final res = await _api.get(Endpoints.classInfo,
          triggerLogoutOn401: false);
      final info = ClassInfo.fromJson(res.data);
      return DashboardData(
          className: info.className,
          totalClassStudents: info.classSize
      );
    } on ApiException catch (e) {
      // The backend says why, e.g. "No class is assigned to your account".
      return DashboardData(
          className: e.message,
          totalClassStudents: 0
      );
    }
  }

  Future<ClassInfo?> _getClassInfo() async {
    try {
      final res = await _api.get(Endpoints.totalStudents,
          triggerLogoutOn401: false);
      final body = res.data;
      if (body is Map<String, dynamic>) return ClassInfo.fromJson(body);
      return null;
    } on ApiException catch (e) {
      _remember(e);
      return null;
    }
  }

  // ---- Primitives ---------------------------------------------------------

  /// GET a count endpoint whose body is a bare number.
  Future<int?> _count(String path) async {
    try {
      final res = await _api.get(path, triggerLogoutOn401: false);
      final body = res.data;
      if (body is int) return body;
      if (body is num) return body.toInt();
      final s = body.toString().replaceAll(RegExp(r'[^0-9\-]'), '');
      if (s.isEmpty) return null;
      return int.tryParse(s);
    } on ApiException catch (e) {
      _remember(e);
      // A single failing stat shouldn't blow up the whole dashboard.
      return null;
    }
  }

  /// Fetch a money total as a double, keeping decimals (pesewas). Unlike
  /// [_count] this never strips the decimal point. A 404 (e.g. the backend's
  /// "no expenses yet" / "no current term" responses) is treated as "unknown"
  /// so the card shows a dash rather than a wrong figure.
  Future<double?> _money(String path) async {
    try {
      final res = await _api.get(path, triggerLogoutOn401: false);
      final body = res.data;
      if (body is num) return body.toDouble();
      if (body is String) return double.tryParse(body.trim());
      return null;
    } on ApiException catch (e) {
      _remember(e);
      return null;
    }
  }

  Future<List<AbsentStudent>> _absentStudents() async {
    try {
      final res = await _api.get(Endpoints.absentStudents, triggerLogoutOn401: false);
      final list = res.data;
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(AbsentStudent.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _remember(e);
    }
    return const [];
  }

  /// Fees per class for the current term. The backend answers 404 with a
  /// reason ("Current semester not added to system", no classes, no fees),
  /// which is kept as the note so the card can say why it's empty.
  Future<({List<ClassFeesSummary> rows, String? note})> _classFees() async {
    try {
      final res = await _api.get(Endpoints.classSummaryFees,
          triggerLogoutOn401: false);
      final list = res.data;
      if (list is List) {
        return (
          rows: list
              .whereType<Map<String, dynamic>>()
              .map(ClassFeesSummary.fromJson)
              .toList(),
          note: null,
        );
      }
      return (rows: const <ClassFeesSummary>[], note: null);
    } on ApiException catch (e) {
      return (
        rows: const <ClassFeesSummary>[],
        note: e.message,
      );
    }
  }

  Future<List<FeesTransaction>> _recentTransactions() async {
    try {
      final res = await _api.get(Endpoints.recentFeesTransactions, triggerLogoutOn401: false);
      final list = res.data;
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(FeesTransaction.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _remember(e);
    }
    return const [];
  }

  Future<List<RecentLog>> _recentLogs() async {
    try {
      final res = await _api.get(Endpoints.recentLogs, triggerLogoutOn401: false);
      final list = res.data;
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(RecentLog.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _remember(e);
    }
    return const [];
  }
}