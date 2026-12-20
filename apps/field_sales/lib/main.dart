import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:dio/dio.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:field_sales/dev/dev_network.dart';
import 'package:field_sales/dev/dev_offline_toggle.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mock_api/mock_api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDB.init();
  final localDb = LocalDB();
  final leadsBox = await localDb.openBox<String>('leads');
  final tokenStore = SecureTokenStore();
  final sessionEvents = SessionEvents();

  final mockAdapter = MockApiAdapter();
  final devNetwork = DevNetwork(mockAdapter);

  final dio = createDio(
    baseUrl: 'https://mock_tyrios.test',
    tokenStore: tokenStore,
    sessionEvents: sessionEvents,
    adapter: mockAdapter,
  );

  final pendingBox = await localDb.openBox<String>(
    'pending_ops',
  ); // via LocalDb, so logout wipes it
  final leadLocal = LeadLocalDataSource(leadsBox);
  final leadRemote = LeadRemoteDataSourceImpl(dio);
  final queue = PendingOperationQueue(pendingBox);
  final syncService = LeadSyncService(
    remote: leadRemote,
    local: leadLocal,
    queue: queue,
  );

  final authRepository = AuthRepositoryImpl(
    dio: dio,
    tokenStore: tokenStore,
    clearLocalData: localDb.clearAll,
  );
  final leadRepository = LeadRepositoryImpl(
    remote: leadRemote,
    local: leadLocal,
    queue: queue,
    sync: syncService,
    session: TokenSessionProvider(tokenStore),
  );
  runApp(
    App(
      dio: dio,
      authRepository: authRepository,
      sessionExpired: sessionEvents.expired,
      devNetwork: devNetwork,
      leadRepository: leadRepository,
    ),
  );
}

class App extends StatelessWidget {
  const App({
    super.key,
    required this.dio,
    required this.authRepository,
    required this.sessionExpired,
    required this.devNetwork,
    required this.leadRepository,
  });

  final Dio dio;
  final AuthRepository authRepository;
  final LeadRepository leadRepository;
  final DevNetwork devNetwork;
  final Stream<void> sessionExpired;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>(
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
            AuthSuccess(:final session) => BlocProvider(
              key: ValueKey(session.email),
              create: (_) => LeadListBloc(
                repository: leadRepository,
                connectivity: devNetwork.connectivity,
              )..add(const LeadListStarted()),
              child: LeadListPage(
                appBarActions: [
                  DevOfflineToggle(network: devNetwork),
                  IconButton(
                    tooltip: 'Log Out',
                    icon: const Icon(Icons.logout),
                    onPressed: () => context.read<AuthCubit>().logout(),
                  ),
                ],
              ),
            ),
            AuthLoading() || UnAuthenticated() => const LoginPage(),
          },
        ),
      ),
    );
  }
}
