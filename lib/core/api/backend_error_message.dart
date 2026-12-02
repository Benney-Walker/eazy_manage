import 'dart:convert';
import 'dart:typed_data';

/// HTTP reason phrases the backend puts in `error`. They are less useful
/// than the client's own wording for the status, so they are never shown.
const _reasonPhrases = {
  'bad request',
  'unauthorized',
  'forbidden',
  'not found',
  'conflict',
  'payload too large',
  'internal server error',
  'bad gateway',
  'service unavailable',
};

/// Longest message shown; longer bodies are cut so a stray stack trace or
/// HTML page can't fill the screen.
const _maxLength = 300;

/// The message the backend sent with an error response, or null when the
/// body has none. Handles every shape the backend uses:
///
/// - `{"message": "..."}` — services, `GlobalExceptionHandler` and the 403
///   access-denied handler (their `error` is a bare reason phrase)
/// - `{"error": "Session expired. Login again", "message": "<Spring text>"}` —
///   the 401 entry point: `error` is the user-facing text
/// - `{"message": {"field": "error", ...}, "errors": {...}}` — validation
///   (400): the field errors are joined, one per line, in the backend's order
/// - `{"errors": [...]}` / `{"errors": {...}}` without a usable `message`
/// - a plain-text body such as `Invalid staff Id`
/// - JSON or text delivered as bytes (PDF downloads use a bytes response)
/// - `{"'message": "..."}` (a key typo in one backend 404)
///
/// HTML pages (e.g. a proxy's 502 page) and bare reason phrases are ignored,
/// so the caller falls back to its own message for the status.
String? backendErrorMessage(dynamic data) {
  if (data == null) return null;
  if (data is Uint8List || data is List<int>) {
    return backendErrorMessage(
        utf8.decode(List<int>.from(data as List), allowMalformed: true));
  }
  if (data is String) return _fromText(data);
  if (data is Map) return _fromMap(data);
  if (data is List) return _join(data);
  return null;
}

String? _fromText(String raw) {
  final text = raw.trim();
  if (text.isEmpty || text.startsWith('<')) return null;
  if (text.startsWith('{') || text.startsWith('[')) {
    try {
      return backendErrorMessage(jsonDecode(text));
    } on FormatException {
      return null;
    }
  }
  return _clip(text);
}

String? _fromMap(Map<dynamic, dynamic> body) {
  // `error` first: the backend sets it to a bare reason phrase ("Bad Request",
  // skipped below) except on the 401 entry point, where it carries the
  // user-facing "Session expired. Login again" and `message` holds Spring's
  // technical text.
  for (final key in const ['error', 'message', "'message", 'errors']) {
    final value = body[key];
    final message = switch (value) {
      final String s when key == 'error' &&
              _reasonPhrases.contains(s.trim().toLowerCase()) =>
        null,
      final String s => s.trim().isEmpty ? null : _clip(s.trim()),
      final Map<dynamic, dynamic> m => _join(m.values),
      final List<dynamic> l => _join(l),
      _ => null,
    };
    if (message != null) return message;
  }
  return null;
}

/// Joins field or record errors, one per line. Items may be strings or
/// objects carrying their own `message`.
String? _join(Iterable<dynamic> items) {
  final lines = <String>[];
  for (final item in items) {
    final line = item is Map ? _fromMap(item) : item?.toString().trim();
    if (line != null && line.isNotEmpty && !lines.contains(line)) {
      lines.add(line);
    }
  }
  return lines.isEmpty ? null : _clip(lines.join('\n'));
}

String _clip(String text) =>
    text.length <= _maxLength ? text : '${text.substring(0, _maxLength)}…';
