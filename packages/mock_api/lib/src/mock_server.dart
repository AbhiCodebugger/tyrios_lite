import 'dart:math';

import 'package:mock_api/src/fake_jwt.dart';
import 'package:mock_api/src/seed_leads.dart';

class MockRequest {
  final String method;
  final String path;
  final Map<String, dynamic> query;
  final Map<String, dynamic> headers;
  final Map<String, dynamic>? body;

  const MockRequest({
    required this.method,
    required this.path,
    this.query = const {},
    this.headers = const {},
    this.body,
  });
}

class MockResponse {
  final int statusCode;
  final Object? body;

  const MockResponse(this.statusCode, this.body);
}

class MockApiConfig {
  final Duration accessTokenTtl;
  final double failureRate;
  final bool failAuthEndPoints;
  final Duration minLatency;
  final Duration maxLatency;
  final int pageSize;

  const MockApiConfig({
    this.accessTokenTtl = const Duration(seconds: 60),
    this.failureRate = 0.1,
    this.failAuthEndPoints = false,
    this.minLatency = const Duration(milliseconds: 150),
    this.maxLatency = const Duration(milliseconds: 500),
    this.pageSize = 20,
  });
}

class MockServer {
  MockServer({
    this._config = const MockApiConfig(),
    Random? random,
    DateTime Function()? clock,
  }) : _random = random ?? Random(),
       _now = clock ?? DateTime.now {
    for (final lead in seedLeads(_now())) {
      _leads[lead['id'] as String] = lead;
    }
  }

  static const _users = {
    'rep1@tyrios.test': 'rep',
    'rep2@tyrios.test': 'rep',
    'manager@tyrios.test': 'manager',
  };
  static const _password = 'Pass@123';
  static const _statuses = {'new', 'contacted', 'qualified', 'won', 'lost'};

  final MockApiConfig _config;
  final Random _random;
  final DateTime Function() _now;
  final Map<String, Map<String, dynamic>> _leads = {};
  final Set<String> _usedRefreshTokens = <String>{};

  Future<MockResponse> handleReq(MockRequest req) async {
    await _simulateLatency();

    final isAuth = req.path.startsWith('/auth/');
    final shouldFail =
        _random.nextDouble() < _config.failureRate &&
        (!isAuth || _config.failAuthEndPoints);

    final lostRes =
        shouldFail &&
        !isAuth &&
        req.method.toUpperCase() == 'POST' &&
        _random.nextBool();

    if (shouldFail && !lostRes) return _serverError();
    final res = _route(req);
    return lostRes ? _serverError() : res;
  }

  MockResponse _route(MockRequest req) {
    final method = req.method.toUpperCase();
    final path = req.path;

    if (method == 'POST' && path == '/auth/token') return _login(req);
    if (method == 'POST' && path == '/auth/refresh') return _refresh(req);

    final claims = _authenticate(req);
    if (claims == null) return _error(401, 'Access token missing or expired');

    if (method == 'GET' && path == '/leads') return _listLeads(req, claims);
    if (method == 'POST' && path == '/leads') return _createLead(req, claims);

    final match = RegExp(r'^/leads/([^/]+)$').firstMatch(path);
    if (method == 'PATCH' && match != null) {
      return _updateLead(match.group(1)!, req, claims);
    }
    return _error(404, 'Not found');
  }

  MockResponse _login(MockRequest req) {
    final email = req.body?['email'];
    final password = req.body?['password'];
    final role = _users[email];
    if (role == null || password != _password) {
      return _error(401, 'Invalid email or password');
    }
    return MockResponse(200, _issueTokens(email as String, role));
  }

  MockResponse _refresh(MockRequest req) {
    final token = req.body?['refreshToken'];
    final email = token is String ? _emailFromRefreshToken(token) : null;

    if (email == null || !_usedRefreshTokens.add(token as String)) {
      return _error(401, 'Invalid refresh token');
    }
    return MockResponse(200, _issueTokens(email, _users[email]!));
  }

  String? _emailFromRefreshToken(String token) {
    final parts = token.split('|');
    if (parts.length != 3 || parts[0] != 'rt') return null;
    return _users.containsKey(parts[1]) ? parts[1] : null;
  }

  Map<String, dynamic> _issueTokens(String email, String role) {
    final access = FakeJwt.encode(
      email: email,
      role: role,
      expiresAt: _now().add(_config.accessTokenTtl),
    );
    final refresh =
        'rt|$email|${_random.nextInt(0x7fffffff)}_${_now().microsecondsSinceEpoch}';
    return {'accessToken': access, 'refreshToken': refresh};
  }

  Map<String, dynamic>? _authenticate(MockRequest req) {
    final header = req.headers['authorization'] ?? '';
    if (!header.startsWith('Bearer ')) return null;
    final claims = FakeJwt.decodePayload(header.substring(7));
    final exp = claims?['exp'];
    if (claims == null || exp is! int) return null;
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
    return _now().isBefore(expiresAt) ? claims : null;
  }

  MockResponse _listLeads(MockRequest req, Map<String, dynamic> claims) {
    final page = max(1, int.tryParse(req.query['page'] ?? '') ?? 1);
    final q = (req.query['q'] ?? '').trim().toLowerCase();

    final visible =
        _leads.values
            .where((l) => _canSee(l, claims))
            .where(
              (l) =>
                  q.isEmpty || (l['name'] as String).toLowerCase().contains(q),
            )
            .toList()
          ..sort(
            (a, b) =>
                (b['updatedAt'] as String).compareTo(a['updatedAt'] as String),
          );

    final start = (page - 1) * _config.pageSize;
    final items = start >= visible.length
        ? <Map<String, dynamic>>[]
        : visible.sublist(start, min(start + _config.pageSize, visible.length));

    return MockResponse(200, {
      'items': items,
      'page': page,
      'hasMore': start + items.length < visible.length,
    });
  }

  MockResponse _createLead(MockRequest req, Map<String, dynamic> claims) {
    final body = req.body ?? {};
    final id = body['id'];
    if (id is! String || id.isEmpty) return _error(400, 'id is required');

    // Idempotency: same id -> return what we already have.
    final existing = _leads[id];
    if (existing != null) return MockResponse(200, existing);

    final problem = _validate(body);
    if (problem != null) return _error(422, problem);

    final isManager = claims['role'] == 'manager';
    final status = (body['status'] as String?) ?? 'new';
    if (_isFinal(status) && !isManager) {
      return _error(403, 'Only managers can mark a lead Won or Lost');
    }

    final assignedTo = isManager && body['assignedTo'] is String
        ? body['assignedTo'] as String
        : claims['email'] as String;

    final lead = <String, dynamic>{
      'id': id,
      'name': (body['name'] as String).trim(),
      'company': (body['company'] as String).trim(),
      'phone': (body['phone'] as String).trim(),
      'status': status,
      'assignedTo': assignedTo,
      'version': 1,
      'updatedAt': _now().toUtc().toIso8601String(),
    };
    _leads[id] = lead;
    return MockResponse(201, lead);
  }

  MockResponse _updateLead(
    String id,
    MockRequest req,
    Map<String, dynamic> claims,
  ) {
    final lead = _leads[id];
    if (lead == null || !_canSee(lead, claims)) {
      return _error(404, 'Lead not found');
    }
    final body = req.body ?? {};
    final version = body['version'];
    if (version is! int) return _error(400, 'version is required');

    if (version != lead['version']) {
      return MockResponse(409, {
        'message': 'Lead has changed',
        'current': lead,
      });
    }

    final status = body['status'];
    if (status != null) {
      if (!_statuses.contains(status)) return _error(422, 'Invalid status');
      if (status != lead['status'] &&
          _isFinal(status) &&
          claims['role'] != 'manager') {
        return _error(403, 'Only managers can mark a lead Won or Lost');
      }
    }

    final updated = <String, dynamic>{
      ...lead,
      for (final key in ['name', 'company', 'phone', 'status'])
        if (body[key] is String) key: (body[key] as String).trim(),
      'version': version + 1,
      'updatedAt': _now().toUtc().toIso8601String(),
    };
    _leads[id] = updated;
    return MockResponse(200, updated);
  }

  bool _canSee(Map<String, dynamic> lead, Map<String, dynamic> claims) =>
      claims['role'] == 'manager' || lead['assignedTo'] == claims['email'];

  bool _isFinal(Object? status) => status == 'won' || status == 'lost';

  String? _validate(Map<String, dynamic> body) {
    for (final key in ['name', 'company', 'phone']) {
      final v = body[key];
      if (v is! String || v.trim().isEmpty) return '$key is required';
    }
    final status = body['status'];
    if (status != null && !_statuses.contains(status)) return 'Invalid status';
    return null;
  }

  MockResponse _error(int status, String message) =>
      MockResponse(status, {'message': message});

  MockResponse _serverError() => _error(500, 'Simulated server error');

  Future<void> _simulateLatency() async {
    final min = _config.minLatency.inMilliseconds;
    final max = _config.maxLatency.inMilliseconds;
    if (max <= 0) return;
    final ms = min + (max > min ? _random.nextInt(max - min) : 0);
    await Future<void>.delayed(Duration(milliseconds: ms));
  }
}
