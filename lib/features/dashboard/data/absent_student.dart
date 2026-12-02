/// A row in the "absent students today" list
/// (`GET /student/v1/absent-students` → `TodaysAbsentees`).
class AbsentStudent {
  final String studentId;
  final String studentName;
  final String className;

  const AbsentStudent({
    required this.studentId,
    required this.studentName,
    required this.className,
  });

  factory AbsentStudent.fromJson(Map<String, dynamic> j) => AbsentStudent(
    studentId: (j['studentId'] ?? '').toString(),
    studentName: (j['studentName'] ?? j['fullName'] ?? '').toString(),
    // The backend sends the class as `studentGrade`.
    className:
        (j['studentGrade'] ?? j['className'] ?? j['levelName'] ?? '').toString(),
  );
}
