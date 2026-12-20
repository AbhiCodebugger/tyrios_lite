import 'package:core_network/core_network.dart';
import 'package:core_network/src/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:core_common/core_common.dart';

Dio createDio({
  required String baseUrl,
  required TokenStore tokenStore,
  required SessionEvents sessionEvents,
  HttpClientAdapter? adapter,
}) {
  BaseOptions options() => BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 15),
    contentType: Headers.jsonContentType,
  );

  final dio = Dio(options());

  final refreshDio = Dio(options());

  if (adapter != null) {
    dio.httpClientAdapter = adapter;
    refreshDio.httpClientAdapter = adapter;
  }

  dio.interceptors.add(
    AuthInterceptor(
      dio: dio,
      refreshDio: refreshDio,
      tokenStore: tokenStore,
      sessionEvents: sessionEvents,
    ),
  );
  return dio;
}
