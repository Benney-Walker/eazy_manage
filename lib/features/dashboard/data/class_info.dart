class ClassInfo {
  final String className;
  final int classSize;

  const ClassInfo({
    required this.className,
    required this.classSize,
  });

  factory ClassInfo.fromJson(Map<String, dynamic> j) => ClassInfo(
    className: (j['className']).toString(),
    classSize: (j['classSize'] as num).toInt(),
  );
}
