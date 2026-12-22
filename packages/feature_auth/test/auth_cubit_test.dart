import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuthRepository implements AuthRepository {
  UserSession? stored;
  Either<Failure, UserSession> loginResult =
      const Left(UnauthroizedFailure('Invalid email or password'));
  int logoutCalls = 0;

  @override
  Future<Either<Failure, UserSession>> login(
          {required String email, required String password}) async =>
      loginResult;

  @override
  Future<UserSession?> restoreSession() async => stored;

  @override
  Future<void> logout() async => logoutCalls++;
}

void main() {
  const rep = UserSession(email: 'rep1@tyrios.test', role: UserRole.rep);

  late FakeAuthRepository repo;
  late StreamController<void> expired;
  late AuthCubit cubit;

  setUp(() {
    repo = FakeAuthRepository();
    expired = StreamController<void>.broadcast();
    cubit = AuthCubit(authRepository: repo, sessionExpired: expired.stream);
  });

  tearDown(() async {
    await cubit.close();
    await expired.close();
  });

  test('start() with a stored session emits Authenticated', () async {
    repo.stored = rep;
    await cubit.start();
    expect(cubit.state, const AuthSuccess(rep));
  });

  test('login success: InProgress then Authenticated', () async {
    repo.loginResult = const Right(rep);
    final future = expectLater(
      cubit.stream,
      emitsInOrder([const AuthLoading(), const AuthSuccess(rep)]),
    );
    await cubit.login('rep1@tyrios.test', 'Pass@123');
    await future;
  });

  test('session expired event logs out and clears data', () async {
    repo.stored = rep;
    await cubit.start();

    expired.add(null);
    await Future<void>.delayed(Duration.zero);

    expect(repo.logoutCalls, 1);
    expect(cubit.state, const UnAuthenticated(failure: UnauthroizedFailure()));
  });
}