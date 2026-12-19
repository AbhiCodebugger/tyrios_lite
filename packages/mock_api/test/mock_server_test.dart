import 'package:flutter_test/flutter_test.dart';
import 'package:mock_api/mock_api.dart';

MockServer newServer({DateTime Function()? clock}) => MockServer(
  config: const MockApiConfig(
    failureRate: 0,
    minLatency: Duration.zero,
    maxLatency: Duration.zero,
  ),
  clock: clock,
);

Future<Map<String, dynamic>> login(MockServer s, String email) async {
  final r = await s.handleReq(
    MockRequest(
      method: 'POST',
      path: '/auth/token',
      body: {'email': email, 'password': 'Pass@123'},
    ),
  );
  expect(r.statusCode, 200);
  return r.body as Map<String, dynamic>;
}

Future<MockResponse> get(
  MockServer s,
  String token,
  String path, [
  Map<String, String> query = const {},
]) => s.handleReq(
  MockRequest(
    method: 'GET',
    path: path,
    query: query,
    headers: {'authorization': 'Bearer $token'},
  ),
);

void main() {
  test('login fails with a wrong password', () async {
    final s = newServer();
    final r = await s.handleReq(
      const MockRequest(
        method: 'POST',
        path: '/auth/token',
        body: {'email': 'rep1@tyrios.test', 'password': 'nope'},
      ),
    );
    expect(r.statusCode, 401);
  });

  test('manager sees all 30 leads, paginated 20 + 10', () async {
    final s = newServer();
    final token =
        (await login(s, 'manager@tyrios.test'))['accessToken'] as String;
    final p1 = (await get(s, token, '/leads', {'page': '1'})).body as Map;
    final p2 = (await get(s, token, '/leads', {'page': '2'})).body as Map;
    expect((p1['items'] as List).length, 20);
    expect(p1['hasMore'], true);
    expect((p2['items'] as List).length, 10);
    expect(p2['hasMore'], false);
  });

  test('refresh token is single use', () async {
    final s = newServer();
    final refresh = (await login(s, 'rep1@tyrios.test'))['refreshToken'];
    final first = await s.handleReq(
      MockRequest(
        method: 'POST',
        path: '/auth/refresh',
        body: {'refreshToken': refresh},
      ),
    );
    final second = await s.handleReq(
      MockRequest(
        method: 'POST',
        path: '/auth/refresh',
        body: {'refreshToken': refresh},
      ),
    );
    expect(first.statusCode, 200);
    expect(second.statusCode, 401);
  });
}
