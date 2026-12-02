import 'api_failure_kind.dart';

class ApiException implements Exception {
  final String message;
  final ApiFailureKind kind;
  final int? statusCode;

  const ApiException(this.message, this.kind, {this.statusCode});

  bool get isSessionExpired => kind == ApiFailureKind.unauthorized;

  @override
  String toString() => 'ApiException($kind, $statusCode): $message';
}
