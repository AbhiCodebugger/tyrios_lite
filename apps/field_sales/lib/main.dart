import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:dio/dio.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mock_api/mock_api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDB.init();
  final localDb = LocalDB();
  final tokenStore = SecureTokenStore();
  final sessionEvents = SessionEvents();

  final dio = createDio(
    baseUrl: 'https://mock_tyrios.test',
    tokenStore: tokenStore,
    sessionEvents: sessionEvents,
    adapter: MockApiAdapter(),
  );

  final authRepository = AuthRepositoryImpl(
    dio: dio,
    tokenStore: tokenStore,
    clearLocalData: localDb.clearAll,
  );
  runApp(
    App(
      dio: dio,
      authRepository: authRepository,
      sessionExpired: sessionEvents.expired,
    ),
  );
}

class App extends StatelessWidget {
  const App({
    super.key,
    required this.dio,
    required this.authRepository,
    required this.sessionExpired,
  });

  final Dio dio;
  final AuthRepository authRepository;
  final Stream<void> sessionExpired;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(
        authRepository: authRepository,
        sessionExpired: sessionExpired,
      )..start(),
      child: MaterialApp(
        title: 'TYRIOS Field Sales',
        theme: ThemeData(useMaterial3: true),
        home: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) => switch (state) {
            AuthInitial() => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            AuthSuccess(:final session) => HomePlaceholder(
              session: session,
              dio: dio,
            ),
            AuthLoading() || UnAuthenticated() => const LoginPage(),
          },
        ),
      ),
    );
  }
}

class HomePlaceholder extends StatefulWidget {
  const HomePlaceholder({super.key, required this.session, required this.dio});

  final UserSession session;
  final Dio dio;

  @override
  State<HomePlaceholder> createState() => _HomePlaceholderState();
}

class _HomePlaceholderState extends State<HomePlaceholder> {
  String _result = 'Tap the button to call GET /leads';

  Future<void> _callLeads() async {
    setState(() => _result = 'Loading...');
    final result = await apiCall(
      () => widget.dio.get<Map<String, dynamic>>('/leads'),
    );
    if (!mounted) return;
    setState(() {
      _result = result.fold(
        (failure) => 'Failed: ${failure.runtimeType} - ${failure.message}',
        (res) => 'OK: ${(res.data!['items'] as List).length} leads on page 1',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home (temporary)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthCubit>().logout(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Signed in as ${widget.session.email}'),
            Text('Role: ${widget.session.role.name}'),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _callLeads,
              child: const Text('Call /leads'),
            ),
            const SizedBox(height: 16),
            Text(_result),
          ],
        ),
      ),
    );
  }
}
