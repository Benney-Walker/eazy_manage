import 'package:eazy_manage/features/results/data/results_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScoreRow.toJson', () {
    test('sends blank marks as 0, which the backend requires', () {
      const row = ScoreRow(
        studentId: 'STD1',
        studentName: 'Ama Mensah',
        classTest1Score: '25',
        groupWorkScore: '  ',
      );

      final body = row.toJson();

      expect(body['classTest1Score'], '25');
      expect(body['groupWorkScore'], '0');
      expect(body['classTest2Score'], '0');
      expect(body['projectScore'], '0');
      expect(body['examScore'], '0');
    });

    test('keeps entered marks and computes derived scores like the backend', () {
      const row = ScoreRow(
        studentId: 'STD1',
        studentName: 'Ama Mensah',
        classTest1Score: '30',
        groupWorkScore: '20',
        classTest2Score: '30',
        projectScore: '20',
        examScore: ' 80 ',
      );

      final body = row.toJson();

      expect(body['examScore'], '80');
      // (30 + 20 + 30 + 20) / 100 * 50 = 50; 80 / 100 * 50 = 40.
      expect(body['classScore'], '50.0');
      expect(body['calculatedExamScore'], '40.0');
    });
  });
}
