import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/logging/app_logger.dart';
import 'pdf_file_writer.dart';

/// Fetches report PDFs (raw bytes) and saves them to disk through the native
/// "Save As" dialog — mirroring the JavaFX FileChooser flow. Used by the
/// reports that have a `generate-*` endpoint.
class ReportPdfService {
  final ApiClient _api;

  ReportPdfService(this._api);

  /// GET [path] as bytes, let the user pick where to save, and write the PDF
  /// there. Returns the saved file's path, or null when the dialog was
  /// cancelled. Throws [ApiException] if the download fails and
  /// [FileSystemException] if the file can't be written.
  Future<String?> downloadAndSave({
    required String path,
    required String suggestedName,
  }) async {
    final bytes = await _api.getBytes(path);
    if (bytes.isEmpty) {
      throw const ApiException(
        'The server returned an empty document.',
        ApiFailureKind.server,
      );
    }

    // On desktop the dialog only picks a path: file_picker 8.x ignores
    // `bytes` on Windows and Linux, so the app writes the file itself
    // (on every desktop, so the behaviour is the same everywhere). Only
    // mobile needs the bytes handed to the plugin.
    final desktop = Platform.isWindows || Platform.isMacOS || Platform.isLinux;
    final chosen = await FilePicker.platform.saveFile(
      dialogTitle: 'Save report',
      fileName: withPdfExtension(suggestedName),
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      bytes: desktop ? null : Uint8List.fromList(bytes),
    );
    if (chosen == null) return null;
    if (!desktop) return chosen;

    final target = withPdfExtension(chosen);
    await writePdfFile(target, bytes);
    AppLog.i('app', 'Report saved',
        '${target.split(RegExp(r'[\\/]')).last} (${bytes.length} bytes)');
    return target;
  }
}

final reportPdfServiceProvider = Provider<ReportPdfService>((ref) {
  return ReportPdfService(ref.watch(apiClientProvider));
});
