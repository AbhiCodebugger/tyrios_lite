import 'package:core_common/core_common.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:field_sales/config/app_config.dart';
import 'package:field_sales/dev/dev_network.dart';
import 'package:field_sales/dev/dev_offline_toggle.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mock_api/mock_api.dart';

Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDB.init();

  final localDb = LocalDB();
  final leadsBox = await localDb.openBox<String>('leads');
  final pendingBox = await localDb.openBox<String>('pending_ops');
  final tokenStore = SecureTokenStore();
  final sessionEvents = SessionEvents();
  final mockAdapter = MockApiAdapter();
  final devNetwork = DevNetwork(
    adapter: mockAdapter,
    real: ConnectivityPlusMonitor(),
  );

  final dio = createDio(
    baseUrl: config.baseUrl,
    tokenStore: tokenStore,
    sessionEvents: sessionEvents,
    adapter: mockAdapter,
  );

  final authRepository = AuthRepositoryImpl(
    dio: dio,
    tokenStore: tokenStore,
    clearLocalData: localDb.clearAll,
  );

  final leadLocal = LeadLocalDataSource(leadsBox);
  final leadRemote = LeadRemoteDataSourceImpl(dio);
  final queue = PendingOperationQueue(pendingBox);
  final syncService = LeadSyncService(
    remote: leadRemote,
    local: leadLocal,
    queue: queue,
  );
  final leadRepository = LeadRepositoryImpl(
    remote: leadRemote,
    local: leadLocal,
    queue: queue,
    sync: syncService,
    session: TokenSessionProvider(tokenStore),
  );

  SyncTrigger(connectivity: devNetwork, sync: syncService.sync).start();

  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  syncService.events.listen((event) {
    final text = switch (event) {
      SyncConflict() =>
        'A lead was updated elsewhere. The latest server version was kept.',
      SyncRejected(:final failure) =>
        'A change could not be saved: ${failure.message}',
    };
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  });

  runApp(
    App(
      config: config,
      authRepository: authRepository,
      leadRepository: leadRepository,
      devNetwork: devNetwork,
      messengerKey: messengerKey,
      sessionExpired: sessionEvents.expired,
    ),
  );
}

class App extends StatelessWidget {
  const App({
    super.key,
    required this.config,
    required this.authRepository,
    required this.sessionExpired,
    required this.devNetwork,
    required this.leadRepository,
    required this.messengerKey,
  });
  final AppConfig config;
  final AuthRepository authRepository;
  final LeadRepository leadRepository;
  final DevNetwork devNetwork;
  final Stream<void> sessionExpired;
  final GlobalKey<ScaffoldMessengerState> messengerKey;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<LeadRepository>.value(
      value: leadRepository,
      child: BlocProvider(
        create: (_) => AuthCubit(
          authRepository: authRepository,
          sessionExpired: sessionExpired,
        )..start(),
        child: MaterialApp(
          title: config.appName,
          theme: TyriosTheme.light(),
          home: BlocBuilder<AuthCubit, AuthState>(
            builder: (context, state) => switch (state) {
              AuthInitial() => const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
              AuthSuccess(:final session) => BlocProvider(
                key: ValueKey(session.email),
                create: (_) => LeadListBloc(
                  repository: leadRepository,
                  connectivity: devNetwork,
                )..add(const LeadListStarted()),
                child: LeadListPage(
                  session: session,
                  appBarActions: [
                    if (config.showDevTools)
                      DevOfflineToggle(network: devNetwork),
                    TyriosIconButton(
                      tooltip: 'Sign out',
                      icon: Icons.logout,
                      onPressed: () => context.read<AuthCubit>().logout(),
                    ),
                  ],
                ),
              ),
              AuthLoading() || UnAuthenticated() => const LoginPage(),
            },
          ),
        ),
      ),
    );
  }
}
