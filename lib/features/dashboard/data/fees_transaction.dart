/// A recent fees transaction row.
class FeesTransaction {
  final String studentName;
  final String amount;
  final String date;

  const FeesTransaction({
    required this.studentName,
    required this.amount,
    required this.date,
  });

  factory FeesTransaction.fromJson(Map<String, dynamic> j) => FeesTransaction(
    studentName: (j['studentName'] ?? j['payerName'] ?? '').toString(),
    amount: (j['amount'] ?? j['amountPaid'] ?? '').toString(),
    date: (j['date'] ?? j['paidAt'] ?? j['createdAt'] ?? '').toString(),
  );
}
