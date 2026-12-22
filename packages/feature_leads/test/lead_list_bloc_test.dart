import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_common/core_common.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLeadRepository extends Mock implements LeadRepository {}

class FakeConnectivity implements ConnectivityMonitor {
  final controller = StreamController<bool>.broadcast();

  @override
  Future<bool> get isOnline async => true;

  @override
  Stream<bool> get onStatusChange => controller.stream;
}

Lead lead(String id, String name) => Lead(
  id: id,
  name: name,
  company: 'Acme',
  phone: '9876543210',
  status: LeadStatus.newLead,
  assignedTo: 'rep1@tyrios.test',
  version: 1,
  updatedAt: DateTime.utc(2026, 1, 1),
);

LeadPage pageOf(List<Lead> items, {int page = 1, bool hasMore = false}) {
  return LeadPage(items: items, page: page, hasMore: hasMore);
}

void main() {
  late MockLeadRepository repo;
  late FakeConnectivity connectivity;

  LeadListBloc build() => LeadListBloc(
    repository: repo,
    connectivity: connectivity,
    searchDebounce: const Duration(milliseconds: 10),
  );

  void stubGetLeads(Either<Failure, LeadPage> result) {
    when(
      () => repo.getLeads(
        page: any(named: 'page'),
        query: any(named: 'query'),
      ),
    ).thenAnswer((_) async => result);
  }

  setUp(() {
    repo = MockLeadRepository();
    connectivity = FakeConnectivity();
  });

  tearDown(() => connectivity.controller.close());

  blocTest<LeadListBloc, LeadListState>(
    "Loading and Success state with lead items",
    build: build,
    setUp: () => stubGetLeads(Right(pageOf([lead('1', 'Sia')]))),
    act: (bloc)=> bloc.add(const LeadListStarted()),
    expect: ()=> [
      isA<LeadListState>().having((s)=> s.status, 'status', LeadListStatus.loading),
      isA<LeadListState>().having((s)=> s.status, 'status', LeadListStatus.success).having((s)=> s.items.length, 'items', 1),
    ]
  );

  blocTest<LeadListBloc, LeadListState>("Failed state with no items", build: build, setUp: ()=> stubGetLeads(const Left(NetworkFailure())),act: (bloc)=>bloc.add(const LeadListStarted()),expect: ()=> [
    isA<LeadListState>().having((s)=> s.status, 'status', LeadListStatus.loading),
    isA<LeadListState>().having((s)=> s.status, 'status', LeadListStatus.failure).having((s)=> s.failure, 'failure', isA<NetworkFailure>())
  ],
  );

  blocTest<LeadListBloc, LeadListState>("Pagination without duplicate items", build: build, setUp: (){
    when(()=> repo.getLeads(page: 1, query: any(named: 'query'))).thenAnswer((_) async => Right(pageOf([lead('1', 'A')], hasMore: true)));
    when(()=> repo.getLeads(page: 2, query: any(named: 'query'))).thenAnswer((_) async => Right(pageOf([lead('1', "A"), lead("2", "B")],page: 2)));
    
  },act: (bloc)async {
    bloc.add(const LeadListStarted());
    await bloc.stream.firstWhere((s)=> s.status == LeadListStatus.success);
    bloc.add(const LeadListNextPageRequested());
  },
  skip: 2,
  expect: ()=> [
    isA<LeadListState>().having((s)=> s.isLoadingMore, 'loadingMore', true),
    isA<LeadListState>().having((s)=> s.items.length, 'items', 2).having((s)=> s.hasMore, 'hasMore', false).having((s)=> s.isLoadingMore, 'loadingMore', false)
  ]
);

blocTest<LeadListBloc, LeadListState>(
    'search: fast typing results in one request for the last query',
    setUp: () => stubGetLeads(Right(pageOf(const []))),
    build: build,
    act: (bloc) => bloc
      ..add(const LeadListQueryChanged('a'))
      ..add(const LeadListQueryChanged('as'))
      ..add(const LeadListQueryChanged('asha')),
    wait: const Duration(milliseconds: 100),
    verify: (_) {
      verify(() => repo.getLeads(page: 1, query: 'asha')).called(1);
      verifyNever(() => repo.getLeads(page: any(named: 'page'), query: 'a'));
      verifyNever(() => repo.getLeads(page: any(named: 'page'), query: 'as'));
    },
  );

  blocTest<LeadListBloc, LeadListState>(
    'connectivity: going offline then online triggers one refresh',
    setUp: () => stubGetLeads(Right(pageOf(const []))),
    build: build,
    act: (bloc) async {
      connectivity.controller.add(false);
      await Future<void>.delayed(Duration.zero);
      connectivity.controller.add(true);
    },
    wait: const Duration(milliseconds: 50),
    verify: (_) {
      verify(() => repo.getLeads(page: 1, query: '')).called(1);
    },
  );

}
