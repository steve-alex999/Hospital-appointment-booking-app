import 'package:material_ui/material_ui.dart';

import '../data/dates.dart';
import '../data/models.dart';
import '../theme/theme.dart';
import 'common.dart';
import 'shell.dart';
import 'ticket.dart';

/// A patient's appointment drawn as a queue slip, with the live queue on it.
class BookingTicket extends StatelessWidget {
  const BookingTicket({super.key, required this.booking, this.onTap});

  final Booking booking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final department = departmentById(booking.departmentId);
    final day = parseDayKey(booking.dayKey);
    final missed = store.wasMissed(booking);
    final queue = store.queueInfo(booking);
    final live = !missed &&
        (booking.status == BookingStatus.queued ||
            booking.status == BookingStatus.serving ||
            booking.status == BookingStatus.held);

    return Ticket(
      onTap: onTap,
      semanticLabel:
          '${department.name}, ${longDay(day)}, token ${booking.token}',
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(department.name, style: LesoText.title),
                    const SizedBox(height: 2),
                    Text(department.room, style: LesoText.small),
                  ],
                ),
              ),
              const SizedBox(width: Gap.m),
              statusPill(booking, missed: missed),
            ],
          ),
          const SizedBox(height: Gap.l),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Fact(
                  label: 'Day',
                  value: friendlyDay(day, store.today),
                  detail: longDay(day),
                ),
              ),
              if (live && booking.status == BookingStatus.queued)
                Expanded(
                  child: _Fact(
                    label: 'Your turn',
                    value: 'About ${clockTime(queue.estimatedTime)}',
                    detail: queue.delayMinutes > 0
                        ? 'Includes a ${queue.delayMinutes} minute delay'
                        : queue.isToday
                            ? 'Updates as the queue moves'
                            : 'Desk opens at 9:00 am',
                  ),
                ),
            ],
          ),
        ],
      ),
      bottom: LayoutBuilder(
        builder: (context, constraints) {
          final side = _QueueSide(booking: booking, queue: queue, missed: missed);
          // On very narrow slips, or with large text, stack instead of squeezing.
          if (constraints.maxWidth < 270) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TokenNumber(booking.token, muted: !live),
                const SizedBox(height: Gap.m),
                side,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TokenNumber(booking.token, muted: !live),
              const SizedBox(width: Gap.l),
              Expanded(
                child: Align(alignment: Alignment.bottomRight, child: side),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, required this.detail});

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: LesoText.small),
        Text(value, style: LesoText.subtitle),
        Text(detail, style: LesoText.small.copyWith(fontSize: 13)),
      ],
    );
  }
}

class _QueueSide extends StatelessWidget {
  const _QueueSide({
    required this.booking,
    required this.queue,
    required this.missed,
  });

  final Booking booking;
  final QueueInfo queue;
  final bool missed;

  @override
  Widget build(BuildContext context) {
    if (missed) {
      return const _SideNote('The day passed before you were seen.');
    }
    switch (booking.status) {
      case BookingStatus.queued:
        final ahead = queue.ahead == 0
            ? 'You are next'
            : queue.ahead == 1
                ? '1 patient ahead of you'
                : '${queue.ahead} patients ahead of you';
        if (!queue.isToday) return _SideNote(ahead);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            ServingBoard(token: queue.nowServing),
            const SizedBox(height: Gap.s),
            Text(ahead, style: LesoText.label, textAlign: TextAlign.right),
          ],
        );
      case BookingStatus.serving:
        return const _SideNote('It is your turn. Go to the desk now.',
            strong: true);
      case BookingStatus.held:
        return const _SideNote(
            'You were called but were not there. Tell the desk you have arrived.');
      case BookingStatus.seen:
        return const _SideNote('Visit finished.');
      case BookingStatus.cancelled:
        return const _SideNote('You cancelled this appointment.');
    }
  }
}

class _SideNote extends StatelessWidget {
  const _SideNote(this.text, {this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Text(
        text,
        textAlign: TextAlign.right,
        style: strong
            ? LesoText.subtitle.copyWith(color: LesoColors.pine)
            : LesoText.small,
      ),
    );
  }
}
