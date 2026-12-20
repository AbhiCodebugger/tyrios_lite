import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:mock_api/mock_api.dart';

class MockApiAdapter implements HttpClientAdapter {
  MockApiAdapter({MockServer? server}) : _server = server ?? MockServer();

  final MockServer _server;

  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'Simulated Offline',
      );
    }
    final response = await _server.handleReq(
      MockRequest(
        method: options.method,
        path: options.path,
        query: _query(options),
        headers: {
          for (final e in options.headers.entries)
            e.key.toLowerCase(): '${e.value}',
        },
        body: await _readBody(options, requestStream),
      ),
    );

    return ResponseBody.fromString(
      jsonEncode(response.body),
      response.statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  Future<Map<String, dynamic>?> _readBody(
    RequestOptions options,
    Stream<Uint8List>? stream,
  ) async {
    if (stream != null) {
      final bytes = await stream.fold<List<int>>(
        <int>[],
        (acc, chunk) => acc..addAll(chunk),
      );
      if (bytes.isEmpty) return null;
      final decoded = jsonDecode(utf8.decode(bytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    }
    final data = options.data;
    return data is Map<String, dynamic> ? data : null;
  }

  Map<String, String> _query(RequestOptions options) => {
    ...Uri.splitQueryString(options.uri.query),
    for (final e in options.queryParameters.entries) e.key: '${e.value}',
  };

  @override
  void close({bool force = false}) {}
}
