import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required AuthRepository authRepository,
    required Stream<void> sessionExpired,
  }) : _repository = authRepository,
       super(const AuthInitial()) {
    _sessionExpiredSubscription = sessionExpired.listen(
      (_) => _onSessionExpired(),
    );
  }
  final AuthRepository _repository;
  late final StreamSubscription<void> _sessionExpiredSubscription;

  Future<void> start() async {
    final session = await _repository.restoreSession();
    emit(session == null ? const UnAuthenticated() : AuthSuccess(session));
  }

  Future<void> login(String email, String password) async {
    emit(const AuthLoading());
    final result = await _repository.login(email: email, password: password);
    result.fold(
      (failure) => emit(UnAuthenticated(failure: failure)),
      (session) => emit(AuthSuccess(session)),
    );
  }

  Future<void> logout() async {
    await _repository.logout();
    emit(const UnAuthenticated());
  }

  Future<void> _onSessionExpired() async {
    await _repository.logout();
    emit(const UnAuthenticated(failure: UnauthroizedFailure()));
  }

  @override
  Future<void> close() async {
    await _sessionExpiredSubscription.cancel();
    return super.close();
  }
}
