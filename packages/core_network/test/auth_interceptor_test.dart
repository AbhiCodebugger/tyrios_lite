import 'dart:typed_data';

import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_api/mock_api.dart';

class InMemoryTokenStore implements TokenStore {
  TokenPair? _tokens;
  @override
  Future<TokenPair?> read() async => _tokens;
  @override
  Future<void> save(TokenPair tokens) async => _tokens = tokens;
  @override
  Future<void> clear() async => _tokens = null;
}

/// Wraps the mock adapter and counts calls to /auth/refresh.
class CountingAdapter implements HttpClientAdapter {
  CountingAdapter(this._inner);
  final HttpClientAdapter _inner;
  int refreshCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    if (options.uri.path == '/auth/refresh') refreshCalls++;
    return _inner.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) => _inner.close(force: force);
}

void main() {
  late DateTime now;
  late CountingAdapter adapter;
  late InMemoryTokenStore store;
  late SessionEvents events;
  late Dio dio;

  setUp(() {
    now = DateTime(2026, 1, 1, 10);
    final server = MockServer(
      config: const MockApiConfig(
        failureRate: 0,
        minLatency: Duration(milliseconds: 20),
        maxLatency: Duration(milliseconds: 21),
      ),
      clock: () => now,
    );
    adapter = CountingAdapter(MockApiAdapter(server: server));
    store = InMemoryTokenStore();
    events = SessionEvents();
    dio = createDio(
      baseUrl: 'https://mock.tyrios.test',
      tokenStore: store,
      sessionEvents: events,
      adapter: adapter,
    );
  });

  Future<void> loginAs(String email) async {
    final res = await dio.post<Map<String, dynamic>>(
      '/auth/token',
      data: {'email': email, 'password': 'Pass@123'},
    );
    await store.save(
      TokenPair(
        accessToken: res.data!['accessToken'] as String,
        refreshToken: res.data!['refreshToken'] as String,
      ),
    );
  }

  test(
    '5 parallel requests with an expired token call exactly 1 refresh',
    () async {
      await loginAs('rep1@tyrios.test');
      now = now.add(const Duration(seconds: 61)); // access token expires

      final responses = await Future.wait(
        List.generate(5, (_) => dio.get<dynamic>('/leads')),
      );

      expect(responses.every((r) => r.statusCode == 200), isTrue);
      expect(adapter.refreshCalls, 1);
    },
  );

  test('a rejected refresh token logs the user out', () async {
    await store.save(
      const TokenPair(accessToken: 'garbage', refreshToken: 'revoked'),
    );
    var expiredEvents = 0;
    events.expired.listen((_) => expiredEvents++);

    final result = await apiCall(() => dio.get<dynamic>('/leads'));
    await Future<void>.delayed(Duration.zero);

    expect(result.fold((f) => f, (_) => null), isA<UnauthroizedFailure>());
    expect(await store.read(), isNull);
    expect(expiredEvents, 1);
  });
}
