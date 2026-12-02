import 'dart:io';

import 'package:eazy_manage/features/reports/data/pdf_file_writer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('withPdfExtension', () {
    test('adds .pdf when the user typed a name without it', () {
      expect(withPdfExtension(r'C:\Reports\Term 1 report'),
          r'C:\Reports\Term 1 report.pdf');
    });

    test('keeps an existing .pdf, in any case', () {
      expect(withPdfExtension(r'C:\Reports\sba.pdf'), r'C:\Reports\sba.pdf');
      expect(withPdfExtension('/tmp/SBA.PDF'), '/tmp/SBA.PDF');
    });
  });

  group('writePdfFile', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('pdf_writer_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('writes every byte to the chosen path', () async {
      final path = '${dir.path}${Platform.pathSeparator}report.pdf';
      final bytes = List<int>.generate(4096, (i) => i % 256);

      await writePdfFile(path, bytes);

      expect(File(path).existsSync(), isTrue);
      expect(File(path).readAsBytesSync(), bytes);
    });

    test('replaces an existing file', () async {
      final path = '${dir.path}${Platform.pathSeparator}report.pdf';
      File(path).writeAsBytesSync(List.filled(10000, 1));

      await writePdfFile(path, [37, 80, 68, 70]); // "%PDF"

      expect(File(path).readAsBytesSync(), [37, 80, 68, 70]);
    });

    test('fails with a FileSystemException when the folder is missing',
        () async {
      final path = '${dir.path}${Platform.pathSeparator}missing'
          '${Platform.pathSeparator}report.pdf';

      await expectLater(
          writePdfFile(path, [1, 2, 3]), throwsA(isA<FileSystemException>()));
    });
  });
}
