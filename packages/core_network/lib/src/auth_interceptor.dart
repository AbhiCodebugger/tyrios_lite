import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';

class _FailedRequest {
  _FailedRequest(this.error, this.handler);

  final DioException error;
  final ErrorInterceptorHandler handler;
}

class _SessionExpired implements Exception {}

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._dio,
    required this._refreshDio,
    required this._tokenStore,
    required this._sessionEvents,
  });

  static const _retryKey = 'retry_auth';

  final Dio _dio, _refreshDio;
  final TokenStore _tokenStore;
  final SessionEvents _sessionEvents;

  bool _isRefreshing = false;

  final List<_FailedRequest> _failedRequests = [];

  bool _isAuthePath(RequestOptions options) =>
      options.path.startsWith('/auth/');

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isAuthePath(options)) {
      final tokens = await _tokenStore.read();
      if (tokens != null) {
        options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final req = err.requestOptions;
    final is401 = err.response?.statusCode == 401;

    if (!is401 || _isAuthePath(req) || req.extra[_retryKey] == true) {
      return handler.next(err);
    }

    if (_isRefreshing) {
      _failedRequests.add(_FailedRequest(err, handler));
      return;
    }

    _isRefreshing = true;
    _failedRequests.add(_FailedRequest(err, handler));

    try {
      final tokens = await _tokenStore.read();
      if (tokens == null) {
        _failedAll();
        return;
      }

      final sent = req.headers['Authorization'];

      final newTokens = sent == 'Bearer ${tokens.accessToken}'
          ? await _refreshToken(tokens)
          : tokens;
      await _retryAll(newTokens);
    } on DioException catch (e) {
      _failedAll(error: e);
    } on _SessionExpired {
      _failedAll();
    } finally {
      _failedRequests.clear();
      _isRefreshing = false;
    }
  }

  Future<TokenPair> _refreshToken(TokenPair token) async {
    try {
      final res = await _refreshDio.post(
        '/auth/refresh',
        data: {'refreshToken': token.refreshToken},
      );
      final newTokens = TokenPair(
        accessToken: res.data!['accessToken'] as String,
        refreshToken: res.data!['refreshToken'] as String,
      );
      await _tokenStore.save(newTokens);
      return newTokens;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        await _tokenStore.clear();
        _sessionEvents.notifyExpired();
        throw _SessionExpired();
      }
      rethrow;
    }
  }

  Future<void> _retryAll(TokenPair tokens) async {
    await Future.wait(
      _failedRequests.map((failedReq) async {
        final oP = failedReq.error.requestOptions;
        final retry = oP.copyWith(
          headers: {
            ...oP.headers,
            'Authorization': 'Bearer ${tokens.accessToken}',
          },
          extra: {...oP.extra, _retryKey: true},
        );
        try {
          failedReq.handler.resolve(await _dio.fetch(retry));
        } on DioException catch (e) {
          failedReq.handler.next(e);
        }
      }),
    );
  }

  void _failedAll({DioException? error}) {
    for (final failed in _failedRequests) {
      failed.handler.next(error ?? failed.error);
    }
  }
}
