import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme/theme.dart';
import 'common.dart';

/// Gives every screen the store, and rebuilds them when it changes.
class StoreScope extends InheritedNotifier<HospitalStore> {
  const StoreScope({super.key, required HospitalStore store, required super.child})
      : super(notifier: store);

  static HospitalStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// For callbacks, where rebuilding on change is not wanted.
  static HospitalStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

class ShellDestination {
  const ShellDestination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The frame around the signed-in screens: a bottom bar on phones, a side
/// panel on wider windows.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.destinations,
    required this.index,
    required this.onSelect,
    required this.body,
    required this.roleLabel,
    required this.email,
    required this.onSignOut,
  });

  final List<ShellDestination> destinations;
  final int index;
  final ValueChanged<int> onSelect;
  final Widget body;
  final String roleLabel;
  final String email;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= kWideLayout;
    if (wide) {
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SidePanel(
              destinations: destinations,
              index: index,
              onSelect: onSelect,
              roleLabel: roleLabel,
              email: email,
              onSignOut: onSignOut,
            ),
            Expanded(child: SafeArea(left: false, child: body)),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        titleSpacing: Gap.l,
        title: const LesoMark(size: 24),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Gap.s),
            child: TextButton.icon(
              onPressed: onSignOut,
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Sign out'),
            ),
          ),
        ],
      ),
      body: SafeArea(top: false, child: body),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: LesoColors.line)),
        ),
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onSelect,
          destinations: [
            for (final d in destinations)
              NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: d.label,
              ),
          ],
        ),
      ),
    );
  }
}

class _SidePanel extends StatelessWidget {
  const _SidePanel({
    required this.destinations,
    required this.index,
    required this.onSelect,
    required this.roleLabel,
    required this.email,
    required this.onSignOut,
  });

  final List<ShellDestination> destinations;
  final int index;
  final ValueChanged<int> onSelect;
  final String roleLabel;
  final String email;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 264,
      color: LesoColors.deepPine,
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.all(Gap.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: LesoMark(onDark: true, size: 30),
              ),
              const SizedBox(height: Gap.huge),
              for (var i = 0; i < destinations.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.xs),
                  child: _SideItem(
                    destination: destinations[i],
                    selected: i == index,
                    onTap: () => onSelect(i),
                  ),
                ),
              const Spacer(),
              Text(
                roleLabel,
                style: LesoText.label.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 2),
              Text(
                email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LesoText.small
                    .copyWith(color: Colors.white.withValues(alpha: 0.72)),
              ),
              const SizedBox(height: Gap.m),
              OutlinedButton.icon(
                onPressed: onSignOut,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                  minimumSize: const Size(64, 46),
                ),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final ShellDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? Colors.white : Colors.white.withValues(alpha: 0.78);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          hoverColor: Colors.white.withValues(alpha: 0.08),
          focusColor: Colors.white.withValues(alpha: 0.16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: 13),
            child: Row(
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  color: selected ? LesoColors.amber : color,
                  size: 22,
                ),
                const SizedBox(width: Gap.m),
                Text(
                  destination.label,
                  style: LesoText.subtitle.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
