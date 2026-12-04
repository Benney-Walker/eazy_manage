class ScoreRow {
  final String studentId;
  final String studentName;

  // Editable components, kept as the text in each cell so a blank stays
  // distinct from 0 while editing.
  final String classTest1Score;
  final String groupWorkScore;
  final String classTest2Score;
  final String projectScore;
  final String examScore;

  const ScoreRow({
    required this.studentId,
    required this.studentName,
    this.classTest1Score = '',
    this.groupWorkScore = '',
    this.classTest2Score = '',
    this.projectScore = '',
    this.examScore = '',
  });

  factory ScoreRow.fromJson(Map<String, dynamic> j) => ScoreRow(
        studentId: (j['studentId'] ?? '').toString(),
        studentName: (j['studentName'] ?? '').toString(),
        classTest1Score: _clean(j['classTest1Score']),
        groupWorkScore: _clean(j['groupWorkScore']),
        classTest2Score: _clean(j['classTest2Score']),
        projectScore: _clean(j['projectScore']),
        examScore: _clean(j['examScore']),
      );

  /// Read a component by column key.
  String valueFor(String key) => switch (key) {
        'classTest1Score' => classTest1Score,
        'groupWorkScore' => groupWorkScore,
        'classTest2Score' => classTest2Score,
        'projectScore' => projectScore,
        'examScore' => examScore,
        _ => '',
      };

  /// Return a new row with one component set.
  ScoreRow withValue(String key, String value) => switch (key) {
        'classTest1Score' => copyWith(classTest1Score: value),
        'groupWorkScore' => copyWith(groupWorkScore: value),
        'classTest2Score' => copyWith(classTest2Score: value),
        'projectScore' => copyWith(projectScore: value),
        'examScore' => copyWith(examScore: value),
        _ => this,
      };

  double get _ct1 => _parse(classTest1Score);
  double get _gw => _parse(groupWorkScore);
  double get _ct2 => _parse(classTest2Score);
  double get _project => _parse(projectScore);
  double get _exam => _parse(examScore);

  /// Continuous-assessment component, scaled to 50.
  double get classScore => ((_ct1 + _gw + _ct2 + _project) / 100.0) * 50.0;

  /// Exam component, scaled to 50.
  double get calculatedExamScore => (_exam / 100.0) * 50.0;

  /// Overall total, out of 100.
  double get total => classScore + calculatedExamScore;

  /// True if any component has been entered.
  bool get hasAnyScore => [
        classTest1Score,
        groupWorkScore,
        classTest2Score,
        projectScore,
        examScore,
      ].any((s) => s.trim().isNotEmpty);

  /// Body entry for the save-scores array: one `StudentsScoresTable` record.
  /// Every mark is a JSON number (the backend's record fields are `double`);
  /// a blank (not entered) mark is sent as 0, the value the backend gives a
  /// student with no scores yet. The backend recomputes class score, exam
  /// score and total from the marks and ignores the derived values sent here.
  Map<String, dynamic> toJson() => {
        'studentId': studentId,
        'studentName': studentName,
        'classTest1Score': _markForSave(classTest1Score),
        'groupWorkScore': _markForSave(groupWorkScore),
        'classTest2Score': _markForSave(classTest2Score),
        'projectScore': _markForSave(projectScore),
        'classScore': _toOneDecimal(classScore),
        'examScore': _markForSave(examScore),
        'calculatedExamScore': _toOneDecimal(calculatedExamScore),
      };

  ScoreRow copyWith({
    String? classTest1Score,
    String? groupWorkScore,
    String? classTest2Score,
    String? projectScore,
    String? examScore,
  }) =>
      ScoreRow(
        studentId: studentId,
        studentName: studentName,
        classTest1Score: classTest1Score ?? this.classTest1Score,
        groupWorkScore: groupWorkScore ?? this.groupWorkScore,
        classTest2Score: classTest2Score ?? this.classTest2Score,
        projectScore: projectScore ?? this.projectScore,
        examScore: examScore ?? this.examScore,
      );

  static double _parse(String s) => double.tryParse(s.trim()) ?? 0;

  /// A cell's mark for the save body: an empty cell is 0. The screen refuses
  /// marks that aren't numbers before saving, so one that gets here throws a
  /// [FormatException] instead of being sent as 0.
  static double _markForSave(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return 0;
    }
    return double.parse(trimmed);
  }

  static const int _tenths = 10;

  /// Rounds like the backend's ScoreRules (one decimal place).
  static double _toOneDecimal(double value) =>
      (value * _tenths).round() / _tenths;

  /// A mark from the load response as the text shown in its cell. The
  /// backend sends numbers (`12.0`, `12.5`); whole numbers are shown without
  /// the decimal. It sends 0 both for "no mark saved yet" and for a saved 0,
  /// so 0 is shown as an empty cell, ready to type into; an empty cell is
  /// saved as 0 again. Strings from older backends are kept as they are, and
  /// null becomes blank.
  static String _clean(dynamic value) {
    if (value is num) {
      if (value == 0) {
        return '';
      }
      final isWhole = value == value.roundToDouble();
      return isWhole ? value.toInt().toString() : value.toString();
    }
    final text = (value ?? '').toString().trim();
    if (text.toLowerCase() == 'null' || double.tryParse(text) == 0) {
      return '';
    }
    return text;
  }
}
