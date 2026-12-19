import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = "No internet connection"]);
}

final class UnauthroizedFailure extends Failure {
  const UnauthroizedFailure([super.message = "Your session has expired"]);
}

final class ForbiddenFailure extends Failure {
  const ForbiddenFailure([
    super.message = "You are not allowed to access this resource",
  ]);
}

final class ConflictFailure extends Failure {
  const ConflictFailure([
    super.message = 'This lead was changed by someone else',
  ]);
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Not found']);
}

final class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server error, please try again']);
}

final class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong']);
}
