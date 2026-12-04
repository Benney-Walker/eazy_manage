import '../../../core/api/api_client.dart';
import '../../../core/api/api_config.dart';
import '../../../core/connectivity/local_first_writer.dart';
import '../../../core/connectivity/outbox.dart';
import 'results_models.dart';

/// Results (Enter Scores) data access. The roster comes straight from the API;
/// the batch score save is **local-first** — recorded to the durable outbox
/// immediately, then pushed now if online or on reconnect if offline.
class ResultsRepository {
  final ApiClient _api;
  final LocalFirstWriter _writer;

  ResultsRepository(this._api, this._writer);

  /// GET /student/v1/load-subject-students/{subjectId}/{semesterId}
  /// → the subject's students with any existing scores.
  Future<SubjectScores> loadSubjectStudents({
    required String subjectId,
    required String semesterId,
  }) async {
    final res = await _api.get(
      Endpoints.loadSubjectStudents(subjectId, semesterId),
      triggerLogoutOn401: false,
    );
    final data = res.data;
    if (data is Map<String, dynamic>) return SubjectScores.fromJson(data);
    // Some backends may return a bare list; wrap it.
    if (data is List) {
      return SubjectScores(
        subjectId: subjectId,
        subjectName: '',
        rows: data
            .whereType<Map<String, dynamic>>()
            .map(ScoreRow.fromJson)
            .toList(),
      );
    }
    return SubjectScores(subjectId: subjectId, subjectName: '', rows: const []);
  }

  /// POST /student/v1/save-scores/{subjectId}/{semesterId} — a JSON array of
  /// every row (see [ScoreRow.toJson]); empty 200. Sent local-first. Online,
  /// it is sent at once: true when the server accepted it; a refusal (400 for
  /// a mark above its maximum, 403, 404, 409) throws the backend's message
  /// and nothing is kept. Offline it is queued and false is returned.
  ///
  /// [subjectName] labels the queued save in Settings and the notification
  /// bell; the id is used when the name is unknown.
  Future<bool> saveScores({
    required String subjectId,
    required String subjectName,
    required String semesterId,
    required List<ScoreRow> rows,
  }) {
    final body = rows.map((r) => r.toJson()).toList();
    final subjectLabel = subjectName.trim().isEmpty ? subjectId : subjectName;
    return _writer.submit(
      method: OutboxMethod.post,
      path: Endpoints.saveScores(subjectId, semesterId),
      description: 'Scores for $subjectLabel (${rows.length} students)',
      body: body,
    );
  }
}
