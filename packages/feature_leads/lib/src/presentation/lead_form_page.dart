import 'package:core_common/core_common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/lead.dart';
import '../domain/entities/lead_status.dart';
import '../domain/repositories/lead_repository.dart';
import '../domain/validators/lead_validators.dart';
import 'lead_form_cubit.dart';
import 'lead_form_state.dart';

/// Pops with `true` when the lead was saved.
class LeadFormPage extends StatelessWidget {
  const LeadFormPage({super.key, required this.session, this.lead});

  final UserSession session;
  final Lead? lead;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LeadFormCubit(
        repository: context.read<LeadRepository>(),
        session: session,
        initial: lead,
      ),
      child: const _LeadFormView(),
    );
  }
}

class _LeadFormView extends StatefulWidget {
  const _LeadFormView();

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
    _phone = TextEditingController(text: initial?.phone ?? '');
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

  String _label(LeadStatus s) =>
      s.apiValue[0].toUpperCase() + s.apiValue.substring(1);

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LeadFormCubit>();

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
        return Scaffold(
          appBar: AppBar(title: Text(cubit.isEdit ? 'Edit lead' : 'New lead')),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _name,
                      enabled: !busy,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: LeadValidators.name,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _company,
                      enabled: !busy,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Company',
                        border: OutlineInputBorder(),
                      ),
                      validator: LeadValidators.company,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phone,
                      enabled: !busy,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone',
                        hintText: '98765 43210',
                        border: OutlineInputBorder(),
                      ),
                      validator: LeadValidators.phone,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<LeadStatus>(
                      initialValue: _status,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final s in cubit.allowedStatuses)
                          DropdownMenuItem(value: s, child: Text(_label(s))),
                      ],
                      onChanged: busy
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _status = value);
                              }
                            },
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: busy ? null : _submit,
                      child: busy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
