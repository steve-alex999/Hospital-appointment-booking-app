import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/shell.dart';
import '../../widgets/ticket.dart';

/// Sign in or create an account, as a patient or as hospital staff.
class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= kWideLayout;
    if (wide) {
      return const Scaffold(
        body: Row(
          children: [
            Expanded(flex: 5, child: _Welcome(compact: false)),
            Expanded(
              flex: 6,
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(Gap.huge),
                    child: SizedBox(width: 440, child: _AuthForm()),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Welcome(compact: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.l, Gap.xl, Gap.l, Gap.huge),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: const _AuthForm(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The dark panel that says what Leso is, with a sample queue slip.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final headline = Text(
      'Book a visit.\nGet a token.\nKnow your turn.',
      style: LesoText.display.copyWith(
        color: Colors.white,
        fontSize: compact ? 30 : 44,
      ),
    );
    final blurb = Text(
      'Pick a department and a day, get a queue token, '
      'and watch the queue move from wherever you are.',
      style: LesoText.body.copyWith(color: Colors.white.withValues(alpha: 0.82)),
    );

    if (compact) {
      return Container(
        color: LesoColors.deepPine,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.l, Gap.xl, Gap.l, Gap.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LesoMark(onDark: true, size: 26),
                const SizedBox(height: Gap.xl),
                headline,
                const SizedBox(height: Gap.m),
                blurb,
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      color: LesoColors.deepPine,
      height: double.infinity,
      child: SafeArea(
        right: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Gap.huge),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LesoMark(onDark: true, size: 32),
                const SizedBox(height: 72),
                headline,
                const SizedBox(height: Gap.l),
                blurb,
                const SizedBox(height: Gap.huge),
                const ExcludeSemantics(child: _SampleSlip()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SampleSlip extends StatelessWidget {
  const _SampleSlip();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Transform.rotate(
        angle: -0.035,
        child: const Ticket(
          top: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Orthopaedics', style: LesoText.title),
              SizedBox(height: 2),
              Text('Block B, ground floor', style: LesoText.small),
              SizedBox(height: Gap.m),
              Text('Your turn', style: LesoText.small),
              Text('About 10:40 am', style: LesoText.subtitle),
            ],
          ),
          bottom: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TokenNumber(14),
              Spacer(),
              ServingBoard(token: 9, caption: '4 patients ahead of you'),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthForm extends StatefulWidget {
  const _AuthForm();

  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  Role _role = Role.patient;
  bool _creating = false;
  bool _showPassword = false;
  bool _tried = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _tried = true;
    });
    if (!_formKey.currentState!.validate()) return;
    final store = StoreScope.read(context);
    try {
      if (_creating) {
        await store.signUp(_email.text, _password.text, _role);
      } else {
        await store.signIn(_email.text, _password.text, _role);
      }
    } on AppError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _useDemo(Role role) async {
    setState(() {
      _error = null;
      _role = role;
      _creating = false;
    });
    try {
      await StoreScope.read(context).signIn(
        role == Role.patient ? kDemoPatientEmail : kDemoStaffEmail,
        kDemoPassword,
        role,
      );
    } on AppError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _resetPassword() async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => _ResetPasswordDialog(initialEmail: _email.text.trim()),
    );
    if (done == true && mounted) {
      setState(() => _error = null);
      _password.clear();
      showToast(context, 'Password changed. Sign in with the new one.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final staff = _role == Role.staff;
    return Form(
      key: _formKey,
      autovalidateMode: _tried
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _creating ? 'Create your account' : 'Sign in',
              style: LesoText.headline,
            ),
            const SizedBox(height: Gap.s),
            Text(
              staff
                  ? 'For the people who run the outpatient desks.'
                  : 'For patients booking a visit.',
              style: LesoText.small,
            ),
            const SizedBox(height: Gap.xl),
            SegmentedButton<Role>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: Role.patient,
                  label: Text('Patient'),
                  icon: Icon(Icons.person_outline, size: 18),
                ),
                ButtonSegment(
                  value: Role.staff,
                  label: Text('Hospital staff'),
                  icon: Icon(Icons.badge_outlined, size: 18),
                ),
              ],
              selected: {_role},
              onSelectionChanged: (roles) => setState(() {
                _role = roles.first;
                _error = null;
              }),
            ),
            const SizedBox(height: Gap.l),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Email address'),
              validator: (v) => HospitalStore.emailProblem(v ?? ''),
            ),
            const SizedBox(height: Gap.m),
            TextFormField(
              controller: _password,
              obscureText: !_showPassword,
              textInputAction: TextInputAction.done,
              autofillHints: [
                _creating ? AutofillHints.newPassword : AutofillHints.password
              ],
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: _creating ? 'At least 8 characters' : null,
                suffixIcon: IconButton(
                  tooltip: _showPassword ? 'Hide password' : 'Show password',
                  icon: Icon(_showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                ),
              ),
              validator: (v) => _creating
                  ? HospitalStore.passwordProblem(v ?? '')
                  : ((v ?? '').isEmpty ? 'Enter your password' : null),
            ),
            if (!_creating)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _resetPassword,
                  child: const Text('Forgot password?'),
                ),
              )
            else
              const SizedBox(height: Gap.l),
            if (_error != null) ...[
              Notice(_error!),
              const SizedBox(height: Gap.m),
            ],
            BusyButton(
              label: _creating ? 'Create account' : 'Sign in',
              onPressed: _submit,
            ),
            const SizedBox(height: Gap.s),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    _creating ? 'Already have an account?' : 'New to Leso?',
                    style: LesoText.small,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _creating = !_creating;
                    _error = null;
                    _tried = false;
                  }),
                  child: Text(_creating ? 'Sign in' : 'Create an account'),
                ),
              ],
            ),
            const SizedBox(height: Gap.xl),
            Panel(
              color: LesoColors.mist,
              borderColor: LesoColors.line,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Just looking around?', style: LesoText.subtitle),
                  const SizedBox(height: 2),
                  const Text(
                    'Open a demo account. Everything is saved on this device only.',
                    style: LesoText.small,
                  ),
                  const SizedBox(height: Gap.m),
                  Wrap(
                    spacing: Gap.s,
                    runSpacing: Gap.s,
                    children: [
                      BusyButton(
                        label: 'Demo patient',
                        kind: BusyButtonKind.outlined,
                        expand: false,
                        onPressed: () => _useDemo(Role.patient),
                      ),
                      BusyButton(
                        label: 'Demo staff',
                        kind: BusyButtonKind.outlined,
                        expand: false,
                        onPressed: () => _useDemo(Role.staff),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  bool _tried = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _error = null;
      _tried = true;
    });
    if (!_formKey.currentState!.validate()) return;
    try {
      await StoreScope.read(context).resetPassword(_email.text, _password.text);
      if (mounted) Navigator.of(context).pop(true);
    } on AppError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset your password'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          autovalidateMode: _tried
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Accounts are kept on this device, so there is no email to '
                  'wait for. Choose a new password here.',
                  style: LesoText.small,
                ),
                const SizedBox(height: Gap.l),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Email address'),
                  validator: (v) => HospitalStore.emailProblem(v ?? ''),
                ),
                const SizedBox(height: Gap.m),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New password',
                    helperText: 'At least 8 characters',
                  ),
                  validator: (v) => HospitalStore.passwordProblem(v ?? ''),
                  onFieldSubmitted: (_) => _save(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: Gap.m),
                  Notice(_error!),
                ],
              ],
            ),
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Go back'),
        ),
        BusyButton(
          label: 'Change password',
          expand: false,
          onPressed: _save,
        ),
      ],
    );
  }
}
