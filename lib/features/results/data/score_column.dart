class ScoreColumn {
  final String key;
  final String label;
  final String shortLabel;
  final double max;

  const ScoreColumn(this.key, this.label, this.shortLabel, this.max);

  // Maximums match the backend's ScoreRules: a mark above one is refused.
  static const classTest1 =
      ScoreColumn('classTest1Score', 'Class Test 1', 'CT1', 30);
  static const groupWork =
      ScoreColumn('groupWorkScore', 'Group Work', 'GW', 20);
  static const classTest2 =
      ScoreColumn('classTest2Score', 'Class Test 2', 'CT2', 30);
  static const project = ScoreColumn('projectScore', 'Project', 'Proj', 20);
  static const exam = ScoreColumn('examScore', 'Exam', 'Exam', 100);

  /// All editable columns, in order.
  static const all = [classTest1, groupWork, classTest2, project, exam];
}
