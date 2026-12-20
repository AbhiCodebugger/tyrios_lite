import 'package:core_common/core_common.dart';
import 'package:equatable/equatable.dart';

enum LeadFormStatus { editing, submitting, saved, failure }

class LeadFormState extends Equatable {
  const LeadFormState({this.status = LeadFormStatus.editing, this.failure});

  final LeadFormStatus status;
  final Failure? failure;

  @override
  List<Object?> get props => [status, failure];
}
