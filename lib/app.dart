import 'package:material_ui/material_ui.dart';

import 'data/models.dart';
import 'data/store.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/patient/patient_shell.dart';
import 'screens/staff/staff_shell.dart';
import 'theme/theme.dart';
import 'widgets/shell.dart';

class LesoApp extends StatefulWidget {
  const LesoApp({super.key, required this.store});

  final HospitalStore store;

  @override
  State<LesoApp> createState() => _LesoAppState();
}

class _LesoAppState extends State<LesoApp> {
  final _navigator = GlobalKey<NavigatorState>();
  String? _lastEmail;

  @override
  void initState() {
    super.initState();
    _lastEmail = widget.store.account?.email;
    widget.store.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChanged);
    super.dispose();
  }

  /// When someone signs in or out, drop any screens the last person left open.
  void _onStoreChanged() {
    final email = widget.store.account?.email;
    if (email == _lastEmail) return;
    _lastEmail = email;
    _navigator.currentState?.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: widget.store,
      child: MaterialApp(
        title: 'Leso',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigator,
        theme: buildLesoTheme(),
        home: const _Gate(),
      ),
    );
  }
}

/// Shows the right side of the app for whoever is signed in.
class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final account = StoreScope.of(context).account;
    if (account == null) return const AuthScreen();
    return switch (account.role) {
      Role.patient => PatientShell(key: ValueKey(account.email)),
      Role.staff => StaffShell(key: ValueKey(account.email)),
    };
  }
}
