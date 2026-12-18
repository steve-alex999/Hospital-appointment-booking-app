import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/storage.dart';
import 'data/store.dart';
import 'theme/theme.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Bootstrap(storage: DeviceStorage()));
}

/// Loads what is saved on the device, then hands over to the app.
class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key, required this.storage});

  final KeyValueStorage storage;

  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late Future<HospitalStore> _loading = HospitalStore.load(widget.storage);

  void _retry() =>
      setState(() => _loading = HospitalStore.load(widget.storage));

  Future<void> _startFresh() async {
    await HospitalStore.erase(widget.storage);
    _retry();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<HospitalStore>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.hasData) return LesoApp(store: snapshot.data!);
        return MaterialApp(
          title: 'Leso',
          debugShowCheckedModeBanner: false,
          theme: buildLesoTheme(),
          home: Scaffold(
            body: Center(
              child: snapshot.hasError
                  ? _LoadFailed(onRetry: _retry, onStartFresh: _startFresh)
                  : const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LesoMark(size: 36),
                        SizedBox(height: Gap.xl),
                        SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                        SizedBox(height: Gap.m),
                        Text('Getting your bookings', style: LesoText.small),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry, required this.onStartFresh});

  final VoidCallback onRetry;
  final Future<void> Function() onStartFresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Gap.xl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(alignment: Alignment.centerLeft, child: LesoMark()),
            const SizedBox(height: Gap.xl),
            const Text('Saved data could not be read', style: LesoText.headline),
            const SizedBox(height: Gap.s),
            const Text(
              'The bookings saved on this device are damaged or from a newer '
              'version of Leso. Try again, or start fresh to clear them and '
              'bring back the demo accounts.',
              style: LesoText.body,
            ),
            const SizedBox(height: Gap.xl),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
            const SizedBox(height: Gap.m),
            BusyButton(
              label: 'Start fresh',
              kind: BusyButtonKind.danger,
              showProgress: false,
              onPressed: () async {
                final sure = await confirmAction(
                  context,
                  title: 'Clear everything saved here?',
                  message:
                      'All accounts and bookings on this device will be removed. This cannot be undone.',
                  confirmLabel: 'Clear and start fresh',
                  destructive: true,
                );
                if (sure) await onStartFresh();
              },
            ),
          ],
        ),
      ),
    );
  }
}
