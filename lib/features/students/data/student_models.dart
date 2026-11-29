class StudentSummary {
  final String studentId;
  final String studentName;

  const StudentSummary({required this.studentId, required this.studentName});

  factory StudentSummary.fromJson(Map<String, dynamic> j) => StudentSummary(
    studentId: (j['studentId'] ?? '').toString(),
    studentName: (j['studentName'] ?? '').toString(),
  );

  Map<String, dynamic> toJson() => {
    'studentId': studentId,
    'studentName': studentName,
  };
}

class ClassOption {
  final String levelId;
  final String levelName;

  const ClassOption({required this.levelId, required this.levelName});

  factory ClassOption.fromJson(Map<String, dynamic> j) => ClassOption(
    levelId: (j['levelId'] ?? '').toString(),
    levelName: (j['levelName'] ?? '').toString(),
  );

  Map<String, dynamic> toJson() => {
    'levelId': levelId,
    'levelName': levelName,
  };

  @override
  bool operator ==(Object other) =>
      other is ClassOption && other.levelId == levelId;

  @override
  int get hashCode => levelId.hashCode;
}

class StudentDetail {
  final String studentId;
  final String firstName;
  final String lastName;
  final String gender;
  final String dateOfBirth;
  final String parentName;
  final String parentPhoneNumber;
  final String gradeId;
  final String status;
  final String homeTown;

  /// Graduation details, set only for graduated students (empty otherwise).
  /// [graduationClassName] is the class they left; it can also be empty for
  /// students who graduated before the backend recorded these details.
  final String graduationDate;
  final String graduationClassName;
  final String graduationAcademicYear;

  const StudentDetail({
    required this.studentId,
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.dateOfBirth,
    required this.parentName,
    required this.parentPhoneNumber,
    required this.gradeId,
    required this.status,
    required this.homeTown,
    this.graduationDate = '',
    this.graduationClassName = '',
    this.graduationAcademicYear = '',
  });

  bool get isGraduated => isGraduatedStatus(status);

  String get fullName => [firstName, lastName]
      .where((p) => p.trim().isNotEmpty)
      .join(' ')
      .trim();

  factory StudentDetail.fromJson(Map<String, dynamic> j) => StudentDetail(
    studentId: (j['studentId'] ?? '').toString(),
    firstName: (j['firstName'] ?? '').toString(),
    lastName: (j['lastName'] ?? '').toString(),
    gender: (j['gender'] ?? '').toString(),
    dateOfBirth: (j['dateOfBirth'] ?? '').toString(),
    parentName: (j['parentName'] ?? '').toString(),
    parentPhoneNumber: (j['parentPhoneNumber'] ?? '').toString(),
    gradeId: (j['gradeId'] ?? '').toString(),
    status: (j['status'] ?? '').toString(),
    homeTown: (j['homeTown'] ?? '').toString(),
    graduationDate: (j['graduationDate'] ?? '').toString(),
    graduationClassName: (j['graduationClassName'] ?? '').toString(),
    graduationAcademicYear: (j['graduationAcademicYear'] ?? '').toString(),
  );

  /// Body for the update endpoint — the field names the backend expects.
  /// A graduated student has no class, so `gradeId` is sent as null for them
  /// (the backend ignores it for GRADUATED and requires it otherwise).
  Map<String, dynamic> toUpdateJson() => {
    'studentId': studentId,
    'firstName': firstName,
    'lastName': lastName,
    'gender': gender,
    'dateOfBirth': dateOfBirth,
    'parentName': parentName,
    'parentPhoneNumber': parentPhoneNumber,
    'gradeId': isGraduated || gradeId.isEmpty ? null : gradeId,
    'status': status,
    'homeTown': homeTown,
  };

  StudentDetail copyWith({
    String? firstName,
    String? lastName,
    String? gender,
    String? dateOfBirth,
    String? parentName,
    String? parentPhoneNumber,
    String? gradeId,
    String? status,
    String? homeTown,
  }) =>
      StudentDetail(
        studentId: studentId,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        gender: gender ?? this.gender,
        dateOfBirth: dateOfBirth ?? this.dateOfBirth,
        parentName: parentName ?? this.parentName,
        parentPhoneNumber: parentPhoneNumber ?? this.parentPhoneNumber,
        gradeId: gradeId ?? this.gradeId,
        status: status ?? this.status,
        homeTown: homeTown ?? this.homeTown,
        graduationDate: graduationDate,
        graduationClassName: graduationClassName,
        graduationAcademicYear: graduationAcademicYear,
      );
}

/// Student status values the backend accepts on `update-student-data`.
const kStudentStatuses = ['ACTIVE', 'INACTIVE', 'GRADUATED'];

bool isGraduatedStatus(String status) =>
    status.trim().toUpperCase() == 'GRADUATED';

/// One row of `GET /student/v1/graduated-students`. The graduation fields can
/// be empty for students who graduated before the backend recorded them.
class GraduatedStudent {
  final String studentId;
  final String studentName;
  final String gender;
  final String parentName;
  final String parentPhoneNumber;
  final String graduationClassName;
  final String graduationAcademicYear;
  final String graduationDate; // yyyy-MM-dd

  const GraduatedStudent({
    required this.studentId,
    required this.studentName,
    this.gender = '',
    this.parentName = '',
    this.parentPhoneNumber = '',
    this.graduationClassName = '',
    this.graduationAcademicYear = '',
    this.graduationDate = '',
  });

  factory GraduatedStudent.fromJson(Map<String, dynamic> j) => GraduatedStudent(
    studentId: (j['studentId'] ?? '').toString(),
    studentName: (j['studentName'] ?? '').toString(),
    gender: (j['gender'] ?? '').toString(),
    parentName: (j['parentName'] ?? '').toString(),
    parentPhoneNumber: (j['parentPhoneNumber'] ?? '').toString(),
    graduationClassName: (j['graduationClassName'] ?? '').toString(),
    graduationAcademicYear: (j['graduationAcademicYear'] ?? '').toString(),
    graduationDate: (j['graduationDate'] ?? '').toString(),
  );
}

/// Label for graduates whose academic year was never recorded.
const kUnrecordedYear = 'Year not recorded';

/// The academic years present in [graduates], newest first (years are
/// `yyyy/yyyy`, so a reverse string sort is chronological). Graduates without
/// a recorded year add [kUnrecordedYear] at the end.
List<String> graduationYears(List<GraduatedStudent> graduates) {
  final years = <String>{};
  var hasUnrecorded = false;
  for (final g in graduates) {
    final y = g.graduationAcademicYear.trim();
    if (y.isEmpty) {
      hasUnrecorded = true;
    } else {
      years.add(y);
    }
  }
  final sorted = years.toList()..sort((a, b) => b.compareTo(a));
  if (hasUnrecorded) sorted.add(kUnrecordedYear);
  return sorted;
}

/// Filters [graduates] by academic [year] (null = all years, [kUnrecordedYear]
/// = those without one) and by a case-insensitive [query] on name or ID.
/// Keeps the backend's order (newest graduation first).
List<GraduatedStudent> filterGraduates(
  List<GraduatedStudent> graduates, {
  String? year,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  return graduates.where((g) {
    if (year != null) {
      final y = g.graduationAcademicYear.trim();
      final matchesYear = year == kUnrecordedYear ? y.isEmpty : y == year;
      if (!matchesYear) return false;
    }
    if (q.isEmpty) return true;
    return g.studentName.toLowerCase().contains(q) ||
        g.studentId.toLowerCase().contains(q);
  }).toList();
}

class NewStudentRequest {
  final String firstName;
  final String lastName;
  final String levelId;
  final String gender;
  final String dateOfBirth; // ISO yyyy-MM-dd
  final String hometown;
  final String parentName;
  final String guardianContact;
  final bool isNew;
  final bool isBorder;

  const NewStudentRequest({
    required this.firstName,
    required this.lastName,
    required this.levelId,
    required this.gender,
    required this.dateOfBirth,
    required this.hometown,
    required this.parentName,
    required this.guardianContact,
    this.isNew = false,
    this.isBorder = false,
  });

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'lastName': lastName,
    'levelId': levelId,
    'gender': gender,
    'dateOfBirth': dateOfBirth,
    'hometown': hometown,
    'parentName': parentName,
    'guardianContact': guardianContact,
    'isNew': isNew,
    'isBorder': isBorder,
  };
}