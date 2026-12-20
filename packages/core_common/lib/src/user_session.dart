import 'package:core_common/core_common.dart';
import 'package:equatable/equatable.dart';

class UserSession extends Equatable {
  const UserSession({required this.email, required this.role});

  final String email;
  final UserRole role;

  @override
  List<Object?> get props => [email, role];
}
