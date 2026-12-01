import 'package:eazy_manage/features/dashboard/data/dashboard_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AbsentStudent.fromJson', () {
    test('reads the class from studentGrade (TodaysAbsentees)', () {
      final a = AbsentStudent.fromJson({
        'studentId': 'STD100200',
        'studentName': 'Ama Mensah',
        'studentGrade': 'JHS 1',
        'instructorName': 'Kofi Owusu',
        'instructorId': 'ST100100',
      });

      expect(a.studentName, 'Ama Mensah');
      expect(a.className, 'JHS 1');
    });
  });

  group('ClassFeesSummary.fromJson', () {
    test('reads the backend strings as numbers', () {
      final f = ClassFeesSummary.fromJson({
        'className': 'JHS 1',
        'totalStudents': '30',
        'expectedFees': '15000.0',
        'amountPaid': '9000.5',
        'outStandingFees': '5999.5',
      });

      expect(f.className, 'JHS 1');
      expect(f.students, 30);
      expect(f.expected, 15000.0);
      expect(f.paid, 9000.5);
      expect(f.outstanding, 5999.5);
    });

    test('accepts numbers and treats missing or bad values as 0', () {
      final f = ClassFeesSummary.fromJson({
        'className': null,
        'totalStudents': 12,
        'expectedFees': 'n/a',
        'amountPaid': null,
      });

      expect(f.className, '');
      expect(f.students, 12);
      expect(f.expected, 0);
      expect(f.paid, 0);
      expect(f.outstanding, 0);
    });
  });

  group('ClassFeesSummary.collectedRatio', () {
    ClassFeesSummary summary(double expected, double paid) => ClassFeesSummary(
          className: 'X',
          students: 1,
          expected: expected,
          paid: paid,
          outstanding: expected - paid,
        );

    test('is paid over expected', () {
      expect(summary(1000, 250).collectedRatio, 0.25);
    });

    test('is 0 when nothing is expected and never above 1', () {
      expect(summary(0, 0).collectedRatio, 0);
      expect(summary(100, 150).collectedRatio, 1);
    });
  });
}
