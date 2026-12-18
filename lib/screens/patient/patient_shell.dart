import 'package:material_ui/material_ui.dart';

import '../../data/dates.dart';
import '../../data/models.dart';
import '../../theme/theme.dart';
import '../../widgets/booking_ticket.dart';
import '../../widgets/common.dart';
import '../../widgets/shell.dart';
import 'book_flow.dart';
import 'booking_detail.dart';
import 'profile_tab.dart';

/// Home, bookings and details for a signed-in patient.
class PatientShell extends StatefulWidget {
  const PatientShell({super.key});

  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  int _tab = 0;

  Future<void> _startBooking() async {
    final store = StoreScope.read(context);
    if (!store.hasProfile) {
      final go = await confirmAction(
        context,
        title: 'Add your details first',
        message:
            'The desk needs your name, age and phone number to find you on the day.',
        confirmLabel: 'Add my details',
        cancelLabel: 'Not now',
      );
      if (go && mounted) setState(() => _tab = 2);
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const BookFlow()),
    );
  }

  void _openBooking(Booking booking) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingDetailScreen(bookingId: booking.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final body = switch (_tab) {
      0 => _HomeTab(
          onBook: _startBooking,
          onOpen: _openBooking,
          onShowBookings: () => setState(() => _tab = 1),
          onShowProfile: () => setState(() => _tab = 2),
        ),
      1 => _BookingsTab(onBook: _startBooking, onOpen: _openBooking),
      _ => const ProfileTab(),
    };
    return AppShell(
      destinations: const [
        ShellDestination('Home', Icons.home_outlined, Icons.home),
        ShellDestination(
            'Bookings', Icons.confirmation_number_outlined, Icons.confirmation_number),
        ShellDestination('My details', Icons.person_outline, Icons.person),
      ],
      index: _tab,
      onSelect: (i) => setState(() => _tab = i),
      roleLabel: store.profile?.name ?? 'Patient',
      email: store.account?.email ?? '',
      onSignOut: () => StoreScope.read(context).signOut(),
      body: body,
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({
    required this.onBook,
    required this.onOpen,
    required this.onShowBookings,
    required this.onShowProfile,
  });

  final VoidCallback onBook;
  final ValueChanged<Booking> onOpen;
  final VoidCallback onShowBookings;
  final VoidCallback onShowProfile;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final upcoming = store.upcomingBookings;
    final next = upcoming.isEmpty ? null : upcoming.first;
    final firstName = store.profile?.name.split(' ').first;

    final appointment = <Widget>[
      if (!store.hasProfile) ...[
        Notice(
          'Add your name, age and phone number before you book.',
          tone: Tone.warn,
          action: Padding(
            padding: const EdgeInsets.only(top: Gap.xs),
            child: TextButton(
              onPressed: onShowProfile,
              style: TextButton.styleFrom(
                foregroundColor: LesoColors.amberInk,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 36),
              ),
              child: const Text('Add my details'),
            ),
          ),
        ),
        const SizedBox(height: Gap.l),
      ],
      if (next != null) ...[
        const Text('Your next appointment', style: LesoText.subtitle),
        const SizedBox(height: Gap.m),
        BookingTicket(booking: next, onTap: () => onOpen(next)),
        if (upcoming.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: Gap.s),
              child: TextButton(
                onPressed: onShowBookings,
                child: Text('See all ${upcoming.length} upcoming appointments'),
              ),
            ),
          ),
      ] else
        EmptyState(
          icon: Icons.event_available_outlined,
          title: 'No appointment coming up',
          message:
              'Book a visit and you will get a queue token for the day you choose.',
          action: FilledButton(
            onPressed: onBook,
            child: const Text('Book an appointment'),
          ),
        ),
    ];

    final side = <Widget>[
      if (next != null) ...[
        FilledButton.icon(
          onPressed: onBook,
          icon: const Icon(Icons.add, size: 20),
          label: const Text('Book another appointment'),
        ),
        const SizedBox(height: Gap.l),
      ],
      const _HowItWorks(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 860;
        return PageBody(
          maxWidth: twoColumns ? 1040 : 640,
          children: [
            Text(
              firstName == null ? 'Welcome to Leso' : 'Hello, $firstName',
              style: LesoText.headline,
            ),
            const SizedBox(height: Gap.xs),
            Text(longDay(store.today), style: LesoText.small),
            const SizedBox(height: Gap.xl),
            if (twoColumns)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: appointment,
                    ),
                  ),
                  const SizedBox(width: Gap.xxl),
                  Expanded(
                    flex: 4,
                    child: Padding(
                      padding: EdgeInsets.only(top: next != null ? 34 : 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: side,
                      ),
                    ),
                  ),
                ],
              )
            else ...[
              ...appointment,
              const SizedBox(height: Gap.xl),
              ...side,
            ],
          ],
        );
      },
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    Widget line(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: Gap.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: LesoColors.pine),
              const SizedBox(width: Gap.m),
              Expanded(child: Text(text, style: LesoText.small)),
            ],
          ),
        );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('How your token works', style: LesoText.subtitle),
          line(Icons.confirmation_number_outlined,
              'Every booking gets a token. Tokens are called in order.'),
          line(Icons.schedule_outlined,
              'Desks open at 9:00 am, Monday to Saturday. Arrive by the time on your token.'),
          line(Icons.pause_circle_outline,
              'If you miss your turn the desk puts you on hold and calls you in once you arrive.'),
        ],
      ),
    );
  }
}

class _BookingsTab extends StatelessWidget {
  const _BookingsTab({required this.onBook, required this.onOpen});

  final VoidCallback onBook;
  final ValueChanged<Booking> onOpen;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final upcoming = store.upcomingBookings;
    final past = store.pastBookings;

    return PageBody(
      maxWidth: 640,
      children: [
        Row(
          children: [
            const Expanded(child: Text('Bookings', style: LesoText.headline)),
            FilledButton.icon(
              onPressed: onBook,
              icon: const Icon(Icons.add, size: 20),
              label: const Text('Book'),
            ),
          ],
        ),
        const SizedBox(height: Gap.xl),
        const Text('Upcoming', style: LesoText.subtitle),
        const SizedBox(height: Gap.m),
        if (upcoming.isEmpty)
          EmptyState(
            icon: Icons.confirmation_number_outlined,
            title: 'Nothing booked',
            message: 'Your queue tokens will show here once you book a visit.',
            action: FilledButton(
              onPressed: onBook,
              child: const Text('Book an appointment'),
            ),
          )
        else
          for (final booking in upcoming)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.l),
              child: BookingTicket(
                booking: booking,
                onTap: () => onOpen(booking),
              ),
            ),
        if (past.isNotEmpty) ...[
          const SizedBox(height: Gap.xl),
          const Text('Earlier', style: LesoText.subtitle),
          const SizedBox(height: Gap.m),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < past.length; i++) ...[
                  if (i > 0) const Divider(),
                  _PastRow(
                    booking: past[i],
                    missed: store.wasMissed(past[i]),
                    onTap: () => onOpen(past[i]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PastRow extends StatelessWidget {
  const _PastRow({
    required this.booking,
    required this.missed,
    required this.onTap,
  });

  final Booking booking;
  final bool missed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final department = departmentById(booking.departmentId);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(Gap.l),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(department.name, style: LesoText.subtitle),
                  const SizedBox(height: 2),
                  Text(
                    '${shortDay(parseDayKey(booking.dayKey))}, token ${booking.token}',
                    style: LesoText.small,
                  ),
                ],
              ),
            ),
            const SizedBox(width: Gap.m),
            statusPill(booking, missed: missed),
          ],
        ),
      ),
    );
  }
}
