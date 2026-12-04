/// One student's row on the score sheet. Marks are kept as the text in their
/// cells, so an empty cell stays empty while the teacher edits.
class ScoreRow {
  final String studentId;
  final String studentName;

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

  /// A row of the score sheet (`scoresTable` of load-subject-students). The
  /// backend sends marks as numbers, and 0 for a student with no saved marks.
  factory ScoreRow.fromJson(Map<String, dynamic> json) => ScoreRow(
        studentId: (json['studentId'] ?? '').toString(),
        studentName: (json['studentName'] ?? '').toString(),
        classTest1Score: _markText(json['classTest1Score']),
        groupWorkScore: _markText(json['groupWorkScore']),
        classTest2Score: _markText(json['classTest2Score']),
        projectScore: _markText(json['projectScore']),
        examScore: _markText(json['examScore']),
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

  /// Body entry for save-scores. Marks are sent as numbers; an empty cell is
  /// sent as 0 (the backend requires every mark). The backend recomputes
  /// class, exam and total scores from the marks and ignores the derived
  /// values sent here; they are rounded to one decimal like the backend's.
  ///
  /// The screen refuses invalid marks before saving, so a mark that isn't a
  /// number throws a [FormatException] here rather than being sent.
  Map<String, dynamic> toJson() => {
        'studentId': studentId,
        'studentName': studentName,
        'classTest1Score': _markForSave(classTest1Score),
        'groupWorkScore': _markForSave(groupWorkScore),
        'classTest2Score': _markForSave(classTest2Score),
        'projectScore': _markForSave(projectScore),
        'classScore': _roundToTenth(classScore),
        'examScore': _markForSave(examScore),
        'calculatedExamScore': _roundToTenth(calculatedExamScore),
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

  static double _parse(String text) => double.tryParse(text.trim()) ?? 0;

  static double _markForSave(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return 0;
    }
    return double.parse(trimmed);
  }

  static double _roundToTenth(double value) => (value * 10).round() / 10;

  /// A mark from the backend as cell text. The backend can't tell "not
  /// entered" from 0 (it sends 0 for both), so 0 is shown as an empty cell,
  /// ready to type into; an empty cell is saved as 0 again. Whole marks drop
  /// the ".0" (12.0 → "12").
  static String _markText(Object? value) {
    final mark =
        value is num ? value.toDouble() : double.tryParse('${value ?? ''}');
    if (mark == null || mark == 0) {
      return '';
    }
    if (mark == mark.roundToDouble()) {
      return mark.toInt().toString();
    }
    return mark.toString();
  }
}
