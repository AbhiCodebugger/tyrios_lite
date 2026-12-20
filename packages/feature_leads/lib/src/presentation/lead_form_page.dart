import 'package:core_common/core_common.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/entities/lead.dart';
import '../domain/entities/lead_status.dart';
import '../domain/repositories/lead_repository.dart';
import '../domain/validators/lead_validators.dart';
import 'lead_copy.dart';
import 'lead_form_cubit.dart';
import 'lead_form_state.dart';

class LeadFormPage extends StatelessWidget {
  const LeadFormPage({
    super.key,
    required this.session,
    this.lead,
    this.offline = false,
  });

  final UserSession session;
  final Lead? lead;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LeadFormCubit(
        repository: context.read<LeadRepository>(),
        session: session,
        initial: lead,
      ),
      child: _LeadFormView(offline: offline),
    );
  }
}

class _LeadFormView extends StatefulWidget {
  const _LeadFormView({required this.offline});

  final bool offline;

  @override
  State<_LeadFormView> createState() => _LeadFormViewState();
}

class _LeadFormViewState extends State<_LeadFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _company;
  late final TextEditingController _phone;
  late LeadStatus _status;

  @override
  void initState() {
    super.initState();
    final initial = context.read<LeadFormCubit>().initial;
    _name = TextEditingController(text: initial?.name ?? '');
    _company = TextEditingController(text: initial?.company ?? '');
    _phone = TextEditingController(
      text: initial == null ? '' : LeadValidators.normalizePhone(initial.phone),
    );
    _status = initial?.status ?? LeadStatus.newLead;
  }

  @override
  void dispose() {
    _name.dispose();
    _company.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<LeadFormCubit>().submit(
      name: _name.text,
      company: _company.text,
      phone: _phone.text,
      status: _status,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LeadFormCubit>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.tyriosColors;
    final mono = context.tyriosMono;

    return BlocConsumer<LeadFormCubit, LeadFormState>(
      listener: (context, state) {
        if (state.status == LeadFormStatus.saved) {
          Navigator.of(context).pop(true);
        } else if (state.status == LeadFormStatus.failure &&
            state.failure != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
        }
      },
      builder: (context, state) {
        final busy = state.status == LeadFormStatus.submitting;
        final allowed = cubit.allowedStatuses.toSet();
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                TyriosHeader(
                  leading: TyriosIconButton(
                    tooltip: 'Back',
                    icon: Icons.arrow_back,
                    onPressed: busy ? null : () => Navigator.of(context).pop(),
                  ),
                  title: cubit.isEdit ? 'Edit Lead' : 'New Lead',
                  trailing: [
                    if (widget.offline)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.warningContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.cloud_off_outlined,
                              size: 14,
                              color: colors.onWarningContainer,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Offline Save',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onWarningContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 448),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Form(
                          key: _formKey,
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const TyriosFieldLabel('Lead Name'),
                                TextFormField(
                                  controller: _name,
                                  enabled: !busy,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g., Priya Nair',
                                  ),
                                  validator: LeadValidators.name,
                                ),
                                const SizedBox(height: 16),
                                const TyriosFieldLabel('Company'),
                                TextFormField(
                                  controller: _company,
                                  enabled: !busy,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g., Kaveri Logistics Pvt Ltd',
                                  ),
                                  validator: LeadValidators.company,
                                ),
                                const SizedBox(height: 16),
                                const TyriosFieldLabel('Mobile Number (India)'),
                                TextFormField(
                                  controller: _phone,
                                  enabled: !busy,
                                  keyboardType: TextInputType.phone,
                                  style: mono.copyWith(color: scheme.onSurface),
                                  decoration: InputDecoration(
                                    hintText: '9845021490',
                                    prefix: Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: Text(
                                        '+91',
                                        style: mono.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                  validator: LeadValidators.phone,
                                ),
                                const SizedBox(height: 16),
                                const TyriosFieldLabel('Lead Status'),
                                DropdownButtonFormField<LeadStatus>(
                                  initialValue: _status,
                                  items: [
                                    for (final status in LeadStatus.values)
                                      DropdownMenuItem(
                                        value: status,
                                        enabled: allowed.contains(status),
                                        child: Text(
                                          allowed.contains(status) ||
                                                  !status.isMangerOnly
                                              ? leadStatusLabel(status)
                                              : '${leadStatusLabel(status)} (Manager only)',
                                        ),
                                      ),
                                  ],
                                  onChanged: busy
                                      ? null
                                      : (value) {
                                          if (value != null &&
                                              allowed.contains(value)) {
                                            setState(() => _status = value);
                                          }
                                        },
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  allowed.contains(LeadStatus.won) &&
                                          allowed.contains(LeadStatus.lost)
                                      ? 'You can close a lead as Won or Lost.'
                                      : 'Sales Reps can update stages up to Qualified.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: busy
                                            ? null
                                            : () => Navigator.of(context).pop(),
                                        child: const Text('Cancel'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: busy ? null : _submit,
                                        child: busy
                                            ? SizedBox(
                                                height: 20,
                                                width: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: scheme.onPrimary,
                                                ),
                                              )
                                            : const Text('Save Lead'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
