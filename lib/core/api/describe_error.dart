import 'api_client.dart';

/// The text to show a user for an error from a provider or a call.
///
/// For an [ApiException] this is the backend's own `message` (or the
/// client's fallback for that status), without the exception's kind and
/// status code, which `toString()` includes for logs.
String describeError(Object? error) {
  if (error is ApiException) return error.message;
  final text = (error ?? '').toString().trim();
  return text.isEmpty ? 'Something went wrong.' : text;
}
