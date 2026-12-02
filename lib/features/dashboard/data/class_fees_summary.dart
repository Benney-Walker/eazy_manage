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
