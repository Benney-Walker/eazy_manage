import 'score_row.dart';

/// The score sheet — `GET /student/v1/load-subject-students/{subjectId}/{semesterId}`
/// → `{subjectName, subjectId, scoresTable[]}` (the backend's `SubjectScores`).
class SubjectScores {
  final String subjectId;
  final String subjectName;
  final List<ScoreRow> rows;

  const SubjectScores({
    required this.subjectId,
    required this.subjectName,
    required this.rows,
  });

  factory SubjectScores.fromJson(Map<String, dynamic> json) => SubjectScores(
        subjectId: (json['subjectId'] ?? '').toString(),
        subjectName: (json['subjectName'] ?? '').toString(),
        rows: (json['scoresTable'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(ScoreRow.fromJson)
                .toList() ??
            const [],
      );
}
