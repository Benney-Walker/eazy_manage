import 'dart:io';

/// [path] with a `.pdf` extension. The Windows save dialog (file_picker 8.x)
/// returns exactly what the user typed, so "Term 1 report" comes back
/// without the extension and the file wouldn't open as a PDF.
String withPdfExtension(String path) =>
    path.toLowerCase().endsWith('.pdf') ? path : '$path.pdf';

/// Writes [bytes] to [path], flushed to disk, and checks the file is there
/// with the expected size. Throws a [FileSystemException] when the file can't
/// be written (no permission, the PDF is open in another program, the drive
/// is full) or doesn't end up complete.
Future<void> writePdfFile(String path, List<int> bytes) async {
  final file = File(path);
  await file.writeAsBytes(bytes, flush: true);
  final written = await file.length();
  if (written != bytes.length) {
    throw FileSystemException(
      'Only $written of ${bytes.length} bytes were written',
      path,
    );
  }
}
