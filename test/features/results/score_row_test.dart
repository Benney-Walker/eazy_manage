import 'package:eazy_manage/features/results/data/results_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScoreRow.toJson', () {
    test('sends marks as numbers and blank marks as 0', () {
      const row = ScoreRow(
        studentId: 'STD1',
        studentName: 'Ama Mensah',
        classTest1Score: '25',
        groupWorkScore: '  ',
        projectScore: '12.5',
      );

      final body = row.toJson();

      expect(body['classTest1Score'], 25.0);
      expect(body['groupWorkScore'], 0.0);
      expect(body['classTest2Score'], 0.0);
      expect(body['projectScore'], 12.5);
      expect(body['examScore'], 0.0);
    });

    test('sends derived scores rounded to one decimal, like the backend', () {
      const row = ScoreRow(
        studentId: 'STD1',
        studentName: 'Ama Mensah',
        classTest1Score: '30',
        groupWorkScore: '20',
        classTest2Score: '29',
        projectScore: '20',
        examScore: ' 81 ',
      );

      final body = row.toJson();

      expect(body['examScore'], 81.0);
      // (30 + 20 + 29 + 20) / 100 * 50 = 49.5; 81 / 100 * 50 = 40.5.
      expect(body['classScore'], 49.5);
      expect(body['calculatedExamScore'], 40.5);
    });

    test('refuses a mark that is not a number instead of sending it', () {
      const row = ScoreRow(
        studentId: 'STD1',
        studentName: 'Ama Mensah',
        examScore: '8.0.1',
      );

      expect(row.toJson, throwsFormatException);
    });
  });

  group('ScoreRow.fromJson', () {
    test('shows 0 (no saved mark) as an empty cell', () {
      final row = ScoreRow.fromJson({
        'studentId': 'STD1',
        'studentName': 'AMA MENSAH',
        'classTest1Score': 0.0,
        'examScore': 0,
      });

      expect(row.classTest1Score, '');
      expect(row.examScore, '');
    });

    test('drops ".0" from whole marks and keeps real decimals', () {
      final row = ScoreRow.fromJson({
        'studentId': 'STD1',
        'studentName': 'AMA MENSAH',
        'classTest1Score': 12.0,
        'groupWorkScore': 17.5,
        'examScore': '64',
      });

      expect(row.classTest1Score, '12');
      expect(row.groupWorkScore, '17.5');
      expect(row.examScore, '64');
    });
  });

  test('SubjectScores reads the score sheet from scoresTable', () {
    final sheet = SubjectScores.fromJson({
      'subjectName': 'Mathematics',
      'subjectId': 'SUB1',
      'scoresTable': [
        {'studentId': 'STD1', 'studentName': 'AMA MENSAH', 'examScore': 70.0},
      ],
    });

    expect(sheet.subjectName, 'Mathematics');
    expect(sheet.rows.single.examScore, '70');
  });
}
