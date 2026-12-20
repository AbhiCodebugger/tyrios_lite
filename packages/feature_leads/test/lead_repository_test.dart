import 'dart:io';

import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

Lead lead(
  String id,
  String name, {
  LeadStatus status = LeadStatus.newLead,
  int minutesAgo = 0,
}) => Lead(
  id: id,
  name: name,
  company: 'Acme',
  phone: '9876543210',
  status: status,
  assignedTo: 'rep1@tyrios.test',
  version: 1,
  updatedAt: DateTime.utc(
    2026,
    1,
    1,
    12,
  ).subtract(Duration(minutes: minutesAgo)),
);

class FakeRemote implements LeadRemoteDataSource {
  LeadPage? page;
  DioException? error;
  int createCalls = 0;

  @override
  Future<LeadPage> fetchPage({required int page, String? query}) async {
    if (error != null) throw error!;
    return this.page!;
  }

  @override
  Future<Lead> create(Lead lead) async {
    createCalls++;
    return lead;
  }

  @override
  Future<Lead> update(Lead lead) async => lead;
}

class FakeSession implements SessionProvider {
  FakeSession(this.session);
  final UserSession? session;
  @override
  Future<UserSession?> current() async => session;
}

DioException offlineError() => DioException(
  requestOptions: RequestOptions(path: '/leads'),
  type: DioExceptionType.connectionError,
);

void main() {
  late Directory dir;
  late Box<String> box;
  late Box<String> pendingBox;
  late FakeRemote remote;
  late LeadLocalDataSource local;

  LeadRepositoryImpl repo({UserRole role = UserRole.rep}) {
    final queue = PendingOperationQueue(pendingBox);
    return LeadRepositoryImpl(
      remote: remote,
      local: local,
      queue: queue,
      sync: LeadSyncService(remote: remote, local: local, queue: queue),
      session: FakeSession(UserSession(email: 'rep1@tyrios.test', role: role)),
    );
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('leads_hive_test');
    Hive.init(dir.path);
    box = await Hive.openBox<String>('leads');
    pendingBox = await Hive.openBox<String>('pending_ops');
    local = LeadLocalDataSource(box);
    remote = FakeRemote();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  test('online: returns remote page and saves it to the cache', () async {
    remote.page = LeadPage(
      items: [lead('1', 'Asha'), lead('2', 'Ravi')],
      page: 1,
      hasMore: false,
    );

    final result = await repo().getLeads(page: 1);

    expect(result.isRight(), isTrue);
    expect(local.all().length, 2);
  });

  test(
    'offline with a filled cache: serves cached leads, fromCache = true',
    () async {
      remote.page = LeadPage(
        items: [lead('1', 'Asha'), lead('2', 'Ravi')],
        page: 1,
        hasMore: false,
      );
      await repo().getLeads(page: 1); // fills the cache

      remote.error = offlineError();
      final result = await repo().getLeads(page: 1);

      final page = result.getOrElse((_) => throw StateError('expected Right'));
      expect(page.fromCache, isTrue);
      expect(page.items.map((l) => l.name), containsAll(['Asha', 'Ravi']));
    },
  );

  test('offline with an empty cache: NetworkFailure reaches the UI', () async {
    remote.error = offlineError();

    final result = await repo().getLeads(page: 1);

    expect(result.fold((f) => f, (_) => null), isA<NetworkFailure>());
  });

  test('rep cannot create a Won lead; remote is never called', () async {
    final result = await repo().createLead(
      lead('9', 'Test', status: LeadStatus.won),
    );

    expect(result.fold((f) => f, (_) => null), isA<ForbiddenFailure>());
    expect(remote.createCalls, 0);
  });
}
