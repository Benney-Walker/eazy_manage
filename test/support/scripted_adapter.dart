import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers each request path with a scripted status code, or throws a
/// connection error for paths listed in [unreachable]. Records call order.
class ScriptedAdapter implements HttpClientAdapter {
  final Map<String, int> statusByPath;
  final Set<String> unreachable;
  final List<String> calls = [];

  ScriptedAdapter({this.statusByPath = const {}, this.unreachable = const {}});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options.path);
    if (unreachable.contains(options.path)) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    final code = statusByPath[options.path] ?? 200;
    return ResponseBody.fromString(
      jsonEncode({'message': 'status $code'}),
      code,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
