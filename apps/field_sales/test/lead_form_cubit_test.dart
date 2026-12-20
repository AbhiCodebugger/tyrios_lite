import 'package:core_common/core_common.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRepo implements LeadRepository {
  final created = <Lead>[];
  final updated = <Lead>[];
  Either<Failure, Lead>? forced;

  @override
  Future<Either<Failure, Lead>> createLead(Lead lead) async {
    created.add(lead);
    return forced ?? Right<Failure, Lead>(lead);
  }

  @override
  Future<Either<Failure, Lead>> updateLead(Lead lead) async {
    updated.add(lead);
    return forced ?? Right<Failure, Lead>(lead);
  }

  @override
  Future<Either<Failure, LeadPage>> getLeads({
    required int page,
    String? query,
  }) => throw UnimplementedError();
}

const rep = UserSession(email: 'rep1@tyrios.test', role: UserRole.rep);
const manager = UserSession(
  email: 'manager@tyrios.test',
  role: UserRole.manager,
);

LeadFormCubit cubitFor(FakeRepo repo, UserSession session, {Lead? initial}) =>
    LeadFormCubit(
      repository: repo,
      session: session,
      initial: initial,
      newId: () => 'fixed-id',
      clock: () => DateTime.utc(2026, 1, 1),
    );

void main() {
  test(
    'create: builds a lead with the generated id and normalised phone',
    () async {
      final repo = FakeRepo();
      final cubit = cubitFor(repo, rep);

      await cubit.submit(
        name: ' Asha Rao ',
        company: 'Acme',
        phone: '+91 98765-43210',
        status: LeadStatus.newLead,
      );

      final lead = repo.created.single;
      expect(lead.id, 'fixed-id');
      expect(lead.name, 'Asha Rao');
      expect(lead.phone, '9876543210');
      expect(lead.assignedTo, 'rep1@tyrios.test');
      expect(cubit.state.status, LeadFormStatus.saved);
    },
  );

  test('reps cannot pick Won or Lost; managers can', () {
    final repOptions = cubitFor(FakeRepo(), rep).allowedStatuses;
    final managerOptions = cubitFor(FakeRepo(), manager).allowedStatuses;

    expect(repOptions, isNot(contains(LeadStatus.won)));
    expect(repOptions, isNot(contains(LeadStatus.lost)));
    expect(managerOptions, containsAll([LeadStatus.won, LeadStatus.lost]));
  });

  test(
    'invalid phone: failure state and the repository is never called',
    () async {
      final repo = FakeRepo();
      final cubit = cubitFor(repo, rep);

      await cubit.submit(
        name: 'Asha',
        company: 'Acme',
        phone: '12345',
        status: LeadStatus.newLead,
      );

      expect(cubit.state.status, LeadFormStatus.failure);
      expect(cubit.state.failure, isA<ValidationFailure>());
      expect(repo.created, isEmpty);
    },
  );
}
