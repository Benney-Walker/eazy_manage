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
      );

      final body = row.toJson();

      expect(body['classTest1Score'], 25.0);
      expect(body['groupWorkScore'], 0.0);
      expect(body['classTest2Score'], 0.0);
      expect(body['projectScore'], 0.0);
      expect(body['examScore'], 0.0);
      expect(body['classTest1Score'], isA<double>());
    });

    test('keeps decimals and computes derived scores like the backend', () {
      const row = ScoreRow(
        studentId: 'STD1',
        studentName: 'Ama Mensah',
        classTest1Score: '30',
        groupWorkScore: '20',
        classTest2Score: '30',
        projectScore: '20',
        examScore: ' 81.2 ',
      );

      final body = row.toJson();

      expect(body['examScore'], 81.2);
      // (30 + 20 + 30 + 20) / 100 * 50 = 50; 81.2 / 100 * 50 = 40.6.
      expect(body['classScore'], 50.0);
      expect(body['calculatedExamScore'], 40.6);
    });
  });

  test('ScoreRow.toJson refuses a mark that is not a number', () {
    const row = ScoreRow(
      studentId: 'STD1',
      studentName: 'Ama Mensah',
      examScore: '8.0.1',
    );

    expect(row.toJson, throwsFormatException);
  });

  group('ScoreRow.fromJson', () {
    test('shows numbers from the backend without a trailing .0', () {
      final row = ScoreRow.fromJson({
        'studentId': 'STD1',
        'studentName': 'AMA MENSAH',
        'classTest1Score': 25.0,
        'groupWorkScore': 12.5,
        'classTest2Score': 0,
        'projectScore': 18.0,
        'examScore': 70.0,
      });

      expect(row.classTest1Score, '25');
      expect(row.groupWorkScore, '12.5');
      expect(row.classTest2Score, '');
      expect(row.projectScore, '18');
      expect(row.examScore, '70');
    });

    test('shows 0 (no mark saved yet) as an empty cell', () {
      final row = ScoreRow.fromJson({
        'studentId': 'STD1',
        'studentName': 'AMA MENSAH',
        'classTest1Score': 0.0,
        'examScore': '0',
      });

      expect(row.classTest1Score, '');
      expect(row.examScore, '');
    });

    test('still reads strings and treats null as blank', () {
      final row = ScoreRow.fromJson({
        'studentId': 'STD1',
        'studentName': 'Ama Mensah',
        'classTest1Score': '25',
        'groupWorkScore': null,
        'classTest2Score': 'null',
      });

      expect(row.classTest1Score, '25');
      expect(row.groupWorkScore, '');
      expect(row.classTest2Score, '');
    });
  });
}
