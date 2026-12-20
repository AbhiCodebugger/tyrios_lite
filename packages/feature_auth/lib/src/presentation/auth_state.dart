import 'package:core_common/core_common.dart';
import 'package:equatable/equatable.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthSuccess extends AuthState {
  const AuthSuccess(this.session);

  final UserSession session;

  @override
  List<Object?> get props => [session];
}

final class UnAuthenticated extends AuthState {
  const UnAuthenticated({this.failure});

  final Failure? failure;

  @override
  List<Object?> get props => [failure];
}
