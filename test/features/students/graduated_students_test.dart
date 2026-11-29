import 'package:eazy_manage/features/students/data/student_models.dart';
import 'package:flutter_test/flutter_test.dart';

GraduatedStudent _grad(String id, String name, String year) => GraduatedStudent(
      studentId: id,
      studentName: name,
      graduationAcademicYear: year,
    );

StudentDetail _detail({required String status, String gradeId = 'LV1'}) =>
    StudentDetail(
      studentId: 'STD1',
      firstName: 'Ama',
      lastName: 'Mensah',
      gender: 'FEMALE',
      dateOfBirth: '2012-03-04',
      parentName: 'Kofi Mensah',
      parentPhoneNumber: '0240000000',
      gradeId: gradeId,
      status: status,
      homeTown: 'Tarkwa',
    );

void main() {
  group('GraduatedStudent.fromJson', () {
    test('reads every field', () {
      final g = GraduatedStudent.fromJson({
        'studentId': 'STD100200',
        'studentName': 'Ama Mensah',
        'gender': 'FEMALE',
        'parentName': 'Kofi Mensah',
        'parentPhoneNumber': '0240000000',
        'graduationClassName': 'JHS 3',
        'graduationAcademicYear': '2025/2026',
        'graduationDate': '2026-07-30',
      });

      expect(g.studentId, 'STD100200');
      expect(g.graduationClassName, 'JHS 3');
      expect(g.graduationAcademicYear, '2025/2026');
      expect(g.graduationDate, '2026-07-30');
    });

    test('turns null graduation fields into empty strings', () {
      final g = GraduatedStudent.fromJson({
        'studentId': 'STD1',
        'studentName': 'Old Graduate',
        'graduationClassName': null,
        'graduationAcademicYear': null,
        'graduationDate': null,
      });

      expect(g.graduationClassName, '');
      expect(g.graduationAcademicYear, '');
      expect(g.graduationDate, '');
    });
  });

  group('graduationYears', () {
    test('lists distinct years newest first, unrecorded last', () {
      final years = graduationYears([
        _grad('1', 'A', '2024/2025'),
        _grad('2', 'B', ''),
        _grad('3', 'C', '2025/2026'),
        _grad('4', 'D', '2024/2025'),
      ]);

      expect(years, ['2025/2026', '2024/2025', kUnrecordedYear]);
    });

    test('is empty for no graduates', () {
      expect(graduationYears(const []), isEmpty);
    });
  });

  group('filterGraduates', () {
    final all = [
      _grad('STD1', 'Ama Mensah', '2025/2026'),
      _grad('STD2', 'Kwame Owusu', '2024/2025'),
      _grad('STD3', 'Akosua Boateng', ''),
    ];

    test('returns everyone with no filters, in the original order', () {
      expect(filterGraduates(all).map((g) => g.studentId),
          ['STD1', 'STD2', 'STD3']);
    });

    test('filters by year', () {
      expect(filterGraduates(all, year: '2024/2025').map((g) => g.studentId),
          ['STD2']);
      expect(
          filterGraduates(all, year: kUnrecordedYear).map((g) => g.studentId),
          ['STD3']);
    });

    test('searches name or ID, case-insensitively', () {
      expect(filterGraduates(all, query: 'OWUSU').map((g) => g.studentId),
          ['STD2']);
      expect(filterGraduates(all, query: ' std3 ').map((g) => g.studentId),
          ['STD3']);
    });

    test('combines year and search', () {
      expect(filterGraduates(all, year: '2025/2026', query: 'kwame'), isEmpty);
    });
  });

  group('StudentDetail', () {
    test('reads graduation details from find-student', () {
      final d = StudentDetail.fromJson({
        'studentId': 'STD1',
        'status': 'GRADUATED',
        'gradeId': null,
        'graduationClassName': 'JHS 3',
        'graduationAcademicYear': '2025/2026',
        'graduationDate': '2026-07-30',
      });

      expect(d.isGraduated, isTrue);
      expect(d.gradeId, '');
      expect(d.graduationClassName, 'JHS 3');
    });

    test('sends no class when saving a graduated student', () {
      final body = _detail(status: 'GRADUATED').toUpdateJson();

      expect(body.containsKey('gradeId'), isTrue);
      expect(body['gradeId'], isNull);
      expect(body['status'], 'GRADUATED');
    });

    test('sends the class for active and inactive students', () {
      expect(_detail(status: 'ACTIVE').toUpdateJson()['gradeId'], 'LV1');
      expect(_detail(status: 'INACTIVE').toUpdateJson()['gradeId'], 'LV1');
    });

    test('copyWith keeps graduation details', () {
      final d = StudentDetail.fromJson({
        'studentId': 'STD1',
        'status': 'GRADUATED',
        'graduationClassName': 'JHS 3',
      }).copyWith(firstName: 'Ama');

      expect(d.graduationClassName, 'JHS 3');
      expect(d.firstName, 'Ama');
    });
  });
}
