/// A recent system/audit log row.
class RecentLog {
  final String action;
  final String createdBy;
  final String date;

  const RecentLog({
    required this.action,
    required this.createdBy,
    required this.date,
  });

  factory RecentLog.fromJson(Map<String, dynamic> j) => RecentLog(
    action: (j['action'] ?? j['message'] ?? j['description'] ?? '').toString(),
    createdBy: (j['createdBy'] ?? j['actor'] ?? '').toString(),
    date: (j['date'] ?? j['time'] ?? j['createdAt'] ?? '').toString(),
  );
}
