import 'score_row.dart';

/// The load response — `GET /student/v1/load-subject-students/{subjectId}/{semesterId}`
/// (mirrors `SubjectScores`).
class SubjectScores {
  final String subjectId;
  final String subjectName;
  final List<ScoreRow> rows;

  const SubjectScores({
    required this.subjectId,
    required this.subjectName,
    required this.rows,
  });

  factory SubjectScores.fromJson(Map<String, dynamic> j) => SubjectScores(
        subjectId: (j['subjectId'] ?? '').toString(),
        subjectName: (j['subjectName'] ?? '').toString(),
        rows: (j['scoresTable'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(ScoreRow.fromJson)
                .toList() ??
            const [],
      );
}
