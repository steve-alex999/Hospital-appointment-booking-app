import 'package:material_ui/material_ui.dart';

import '../../data/dates.dart';
import '../../data/models.dart';
import '../../theme/theme.dart';
import '../../widgets/booking_ticket.dart';
import '../../widgets/common.dart';
import '../../widgets/shell.dart';
import 'book_flow.dart';
import 'calendar_link.dart';

/// One appointment: its token, the live queue, and what can be done with it.
class BookingDetailScreen extends StatelessWidget {
  const BookingDetailScreen({super.key, required this.bookingId});

  final String bookingId;

  Future<void> _cancel(BuildContext context, Booking booking) async {
    final department = departmentById(booking.departmentId);
    final day = parseDayKey(booking.dayKey);
    final sure = await confirmAction(
      context,
      title: 'Cancel this appointment?',
      message:
          '${department.name} on ${longDay(day)}. You will lose token ${booking.token}, and it cannot be given back.',
      confirmLabel: 'Cancel appointment',
      cancelLabel: 'Keep it',
      destructive: true,
    );
    if (!sure || !context.mounted) return;
    try {
      await StoreScope.read(context).cancel(booking.id);
      if (!context.mounted) return;
      showToast(context, 'Appointment cancelled');
      Navigator.of(context).pop();
    } on AppError catch (e) {
      if (context.mounted) showToast(context, e.message);
    }
  }

  Future<void> _move(BuildContext context, Booking booking) async {
    final moved = await Navigator.of(context).push<Booking>(
      MaterialPageRoute(builder: (_) => RescheduleScreen(booking: booking)),
    );
    if (moved == null || !context.mounted) return;
    showToast(context,
        'Appointment moved to ${shortDay(parseDayKey(moved.dayKey))}');
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => BookingDetailScreen(bookingId: moved.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final booking = store.bookingById(bookingId);

    if (booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Appointment')),
        body: PageBody(
          maxWidth: 560,
          children: [
            EmptyState(
              icon: Icons.event_busy_outlined,
              title: 'This appointment is no longer here',
              message: 'It may have been moved to another day.',
              action: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to bookings'),
              ),
            ),
          ],
        ),
      );
    }

    final queue = store.queueInfo(booking);
    final canChange = store.canChange(booking);

    return Scaffold(
      appBar: AppBar(title: const Text('Appointment')),
      body: SafeArea(
        top: false,
        child: PageBody(
          maxWidth: 560,
          children: [
            BookingTicket(booking: booking),
            if (canChange && queue.isToday && queue.delayMinutes > 0) ...[
              const SizedBox(height: Gap.m),
              Notice(
                'The desk is running about ${queue.delayMinutes} minutes late today.',
                tone: Tone.warn,
              ),
            ],
            const SizedBox(height: Gap.xl),
            Panel(
              padding:
                  const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.s),
              child: Column(
                children: [
                  DetailRow('Patient',
                      '${booking.patientName}, ${booking.patientAge}, ${booking.patientGender}'),
                  const Divider(),
                  DetailRow('Phone', booking.patientPhone),
                  const Divider(),
                  DetailRow('Booked on', shortDay(booking.createdAt)),
                ],
              ),
            ),
            if (canChange) ...[
              const SizedBox(height: Gap.xl),
              AddToCalendarButton(booking: booking),
              const SizedBox(height: Gap.m),
              BusyButton(
                label: 'Move to another day',
                icon: Icons.event_repeat_outlined,
                kind: BusyButtonKind.outlined,
                showProgress: false,
                onPressed: () => _move(context, booking),
              ),
              const SizedBox(height: Gap.m),
              BusyButton(
                label: 'Cancel appointment',
                kind: BusyButtonKind.danger,
                showProgress: false,
                onPressed: () => _cancel(context, booking),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
