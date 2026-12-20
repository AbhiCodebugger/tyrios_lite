import 'package:core_common/core_common.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../domain/entities/lead.dart';
import '../domain/entities/lead_status.dart';
import '../domain/repositories/lead_repository.dart';
import '../domain/validators/lead_validators.dart';
import 'lead_form_state.dart';

class LeadFormCubit extends Cubit<LeadFormState> {
  LeadFormCubit({
    required this._repository,
    required this._session,
    this.initial,
    String Function()? newId,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       // Generated once, when the form opens: retries re-send the same id.
       _createId = (newId ?? () => const Uuid().v4())(),
       super(const LeadFormState());

  final LeadRepository _repository;
  final UserSession _session;
  final DateTime Function() _clock;
  final String _createId;

  /// The lead being edited, or null when creating.
  final Lead? initial;

  bool get isEdit => initial != null;

  /// Reps never see Won/Lost, unless the lead already has that status.
  List<LeadStatus> get allowedStatuses => LeadStatus.values
      .where(
        (s) =>
            _session.role.isManger || !s.isMangerOnly || s == initial?.status,
      )
      .toList();

  Future<void> submit({
    required String name,
    required String company,
    required String phone,
    required LeadStatus status,
  }) async {
    if (state.status == LeadFormStatus.submitting) return;

    final error =
        LeadValidators.name(name) ??
        LeadValidators.company(company) ??
        LeadValidators.phone(phone);
    if (error != null) {
      emit(
        LeadFormState(
          status: LeadFormStatus.failure,
          failure: ValidationFailure(error),
        ),
      );
      return;
    }

    emit(const LeadFormState(status: LeadFormStatus.submitting));

    final cleanName = name.trim();
    final cleanCompany = company.trim();
    final cleanPhone = LeadValidators.normalizePhone(phone.trim());

    final base = initial;
    final result = base == null
        ? await _repository.createLead(
            Lead(
              id: _createId,
              name: cleanName,
              company: cleanCompany,
              phone: cleanPhone,
              status: status,
              assignedTo: _session.email,
              version: 1,
              updatedAt: _clock().toUtc(),
            ),
          )
        : await _repository.updateLead(
            base.copyWith(
              name: cleanName,
              company: cleanCompany,
              phone: cleanPhone,
              status: status,
            ),
          );

    result.fold(
      (failure) =>
          emit(LeadFormState(status: LeadFormStatus.failure, failure: failure)),
      (_) => emit(const LeadFormState(status: LeadFormStatus.saved)),
    );
  }
}
