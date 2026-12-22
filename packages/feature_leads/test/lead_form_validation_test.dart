import 'package:core_common/core_common.dart';
import 'package:core_ui/core_ui.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLeadRepository extends Mock implements LeadRepository {}

const rep = UserSession(email: 'rep1@tyrios.test', role: UserRole.rep);

Lead _anyLead() => Lead(
      id: 'x',
      name: 'x',
      company: 'x',
      phone: '9876543210',
      status: LeadStatus.newLead,
      assignedTo: 'x',
      version: 1,
      updatedAt: DateTime.utc(2026, 1, 1),
    );

void main() {
  late MockLeadRepository repo;

  setUpAll(() => registerFallbackValue(_anyLead()));
  setUp(() => repo = MockLeadRepository());

  /// The form is pushed from a launcher, because it pops itself after saving.
  Future<void> openForm(WidgetTester tester) async {
    await tester.pumpWidget(
      RepositoryProvider<LeadRepository>.value(
        value: repo,
        child: MaterialApp(
          theme: TyriosTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LeadFormPage(session: rep),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('empty form shows errors and never calls the repository',
      (tester) async {
    await openForm(tester);

    await tester.tap(find.text('Save Lead'));
    await tester.pump();

    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Company is required'), findsOneWidget);
    expect(find.text('Phone is required'), findsOneWidget);
    verifyNever(() => repo.createLead(any()));
  });

  testWidgets('invalid phone is rejected, valid phone saves', (tester) async {
    when(() => repo.createLead(any()))
        .thenAnswer((_) async => Right<Failure, Lead>(_anyLead()));
    await openForm(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Asha Rao');
    await tester.enterText(fields.at(1), 'Acme');
    await tester.enterText(fields.at(2), '12345');
    await tester.tap(find.text('Save Lead'));
    await tester.pump();

    expect(find.text('Enter a valid 10-digit Indian mobile number'),
        findsOneWidget);
    verifyNever(() => repo.createLead(any()));

    await tester.enterText(fields.at(2), '+91 98765-43210');
    await tester.tap(find.text('Save Lead'));
    await tester.pumpAndSettle();

    verify(() => repo.createLead(any())).called(1);
    expect(find.text('New lead'), findsNothing); // the form closed itself
  });

  testWidgets('rep status dropdown has no Won or Lost', (tester) async {
    await openForm(tester);

    await tester.tap(find.byType(DropdownButtonFormField<LeadStatus>));
    await tester.pumpAndSettle();

    expect(find.text('Qualified'), findsWidgets);
    expect(find.text('Won'), findsNothing);
    expect(find.text('Lost'), findsNothing);
  });
}