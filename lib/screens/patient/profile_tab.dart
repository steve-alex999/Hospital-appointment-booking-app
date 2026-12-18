import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../theme/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/shell.dart';

const _genders = ['Female', 'Male', 'Other', 'Prefer not to say'];

/// The patient's own details, which the desk uses to find them.
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _age = TextEditingController();
  String? _gender;
  String? _error;
  bool _tried = false;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final profile = StoreScope.read(context).profile;
    if (profile != null) {
      _name.text = profile.name;
      _phone.text = profile.phone;
      _age.text = '${profile.age}';
      _gender = _genders.contains(profile.gender) ? profile.gender : null;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _age.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _error = null;
      _tried = true;
    });
    if (!_formKey.currentState!.validate()) return;
    try {
      await StoreScope.read(context).saveProfile(Profile(
        name: _name.text,
        phone: _phone.text,
        age: int.parse(_age.text),
        gender: _gender!,
      ));
      if (mounted) showToast(context, 'Details saved');
    } on AppError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final isNew = !store.hasProfile;

    return PageBody(
      maxWidth: 560,
      children: [
        const Text('My details', style: LesoText.headline),
        const SizedBox(height: Gap.xs),
        Text(
          isNew
              ? 'Add these once. The desk uses them to find you on the day.'
              : 'The desk uses these to find you on the day.',
          style: LesoText.small,
        ),
        const SizedBox(height: Gap.xl),
        Form(
          key: _formKey,
          autovalidateMode: _tried
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (v) => (v ?? '').trim().length < 2
                    ? 'Enter your full name'
                    : null,
              ),
              const SizedBox(height: Gap.m),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumber],
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                  LengthLimitingTextInputFormatter(16),
                ],
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  helperText: '10 digits, for example 98765 43210',
                ),
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
                  if (digits.isEmpty) return 'Enter your phone number';
                  if (!RegExp(r'^\+?[0-9]{10,13}$').hasMatch(digits)) {
                    return 'Enter a phone number with 10 digits';
                  }
                  return null;
                },
              ),
              const SizedBox(height: Gap.m),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 150,
                    child: TextFormField(
                      controller: _age,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: const InputDecoration(labelText: 'Age'),
                      validator: (v) {
                        final age = int.tryParse(v ?? '');
                        if (age == null) return 'Enter your age';
                        if (age > 120) return 'Check your age';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: Gap.m),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _gender,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Gender'),
                      items: [
                        for (final g in _genders)
                          DropdownMenuItem(value: g, child: Text(g)),
                      ],
                      onChanged: (g) => setState(() => _gender = g),
                      validator: (g) => g == null ? 'Choose one' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.xl),
              if (_error != null) ...[
                Notice(_error!),
                const SizedBox(height: Gap.m),
              ],
              BusyButton(label: 'Save details', onPressed: _save),
            ],
          ),
        ),
        const SizedBox(height: Gap.xxl),
        Panel(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Signed in as', style: LesoText.small),
                    Text(store.account?.email ?? '', style: LesoText.subtitle),
                  ],
                ),
              ),
              const SizedBox(width: Gap.m),
              OutlinedButton(
                onPressed: () => StoreScope.read(context).signOut(),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
