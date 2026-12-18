import 'package:material_ui/material_ui.dart';

import '../../data/dates.dart';
import '../../data/models.dart';
import '../../theme/theme.dart';
import '../../widgets/booking_ticket.dart';
import '../../widgets/common.dart';
import '../../widgets/day_calendar.dart';
import '../../widgets/shell.dart';
import 'calendar_link.dart';

/// How a day looks on the calendar for the patient who is booking.
DayMark markForAvailability(DayAvailability a) {
  switch (a.state) {
    case DayState.open:
      return DayMark(
        caption: '${a.left} left',
        tone: a.left <= 3 ? DayTone.low : DayTone.open,
        spoken: '${a.left} of ${a.limit} tokens left',
      );
    case DayState.full:
      return const DayMark(
        caption: 'Full',
        enabled: false,
        tone: DayTone.blocked,
        spoken: 'fully booked',
      );
    case DayState.closed:
      return const DayMark(
        caption: 'Closed',
        enabled: false,
        tone: DayTone.blocked,
        spoken: 'desks closed',
      );
    case DayState.alreadyBooked:
      return const DayMark(
        caption: 'Booked',
        enabled: false,
        tone: DayTone.booked,
        spoken: 'you already have an appointment here',
      );
    case DayState.outOfRange:
      return const DayMark(caption: '', enabled: false, tone: DayTone.blocked);
  }
}

class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      'The number under each date is how many tokens are left. '
      'Desks are closed on Sundays.',
      style: LesoText.small,
    );
  }
}

/// Department, then day, then review: the three steps to a token.
class BookFlow extends StatefulWidget {
  const BookFlow({super.key});

  @override
  State<BookFlow> createState() => _BookFlowState();
}

class _BookFlowState extends State<BookFlow> {
  int _step = 0;
  Department? _department;
  DateTime? _day;
  Booking? _booked;
  String? _error;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _back() {
    if (_step == 0 || _booked != null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _step -= 1;
        _error = null;
      });
    }
  }

  Future<void> _book() async {
    setState(() => _error = null);
    try {
      final booking =
          await StoreScope.read(context).book(_department!.id, _day!);
      if (mounted) setState(() => _booked = booking);
    } on AppError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booked = _booked;
    return PopScope(
      canPop: _step == 0 || booked != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: booked != null || _step == 0 ? 'Close' : 'Back',
            icon: Icon(booked != null || _step == 0
                ? Icons.close
                : Icons.arrow_back),
            onPressed: _back,
          ),
          title: Text(booked != null ? 'Booked' : 'Book an appointment'),
        ),
        body: SafeArea(
          top: false,
          child: booked != null
              ? _Booked(booking: booked)
              : Column(
                  children: [
                    _Steps(current: _step),
                    Expanded(child: _stepBody()),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _stepBody() {
    switch (_step) {
      case 0:
        return _DepartmentStep(
          search: _search,
          selected: _department,
          onPick: (d) => setState(() {
            if (_department?.id != d.id) _day = null;
            _department = d;
            _step = 1;
          }),
        );
      case 1:
        return _DayStep(
          department: _department!,
          selected: _day,
          onSelect: (d) => setState(() => _day = d),
          onChangeDepartment: () => setState(() => _step = 0),
          onContinue: () => setState(() => _step = 2),
        );
      default:
        return _ReviewStep(
          department: _department!,
          day: _day!,
          error: _error,
          onBook: _book,
          onChangeDay: () => setState(() {
            _step = 1;
            _error = null;
          }),
        );
    }
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.current});

  final int current;

  static const _names = ['Department', 'Day', 'Review'];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${current + 1} of 3, ${_names[current]}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(Gap.l, Gap.xs, Gap.l, Gap.m),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: LesoColors.line)),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Row(
              children: [
                for (var i = 0; i < _names.length; i++) ...[
                  if (i > 0) const SizedBox(width: Gap.s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: i <= current
                                ? LesoColors.pine
                                : LesoColors.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${i + 1}. ${_names[i]}',
                          style: LesoText.small.copyWith(
                            fontSize: 13,
                            fontWeight:
                                i == current ? FontWeight.w700 : FontWeight.w400,
                            color:
                                i <= current ? LesoColors.pine : LesoColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DepartmentStep extends StatefulWidget {
  const _DepartmentStep({
    required this.search,
    required this.selected,
    required this.onPick,
  });

  final TextEditingController search;
  final Department? selected;
  final ValueChanged<Department> onPick;

  @override
  State<_DepartmentStep> createState() => _DepartmentStepState();
}

class _DepartmentStepState extends State<_DepartmentStep> {
  @override
  Widget build(BuildContext context) {
    final query = widget.search.text.trim().toLowerCase();
    final matches = kDepartments
        .where((d) =>
            query.isEmpty ||
            d.name.toLowerCase().contains(query) ||
            d.treats.toLowerCase().contains(query))
        .toList();

    return PageBody(
      maxWidth: 640,
      children: [
        const Text('Which department do you need?', style: LesoText.headline),
        const SizedBox(height: Gap.l),
        TextField(
          controller: widget.search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'Search departments',
            hintText: 'Try “eyes” or “children”',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(widget.search.clear),
                  ),
          ),
        ),
        const SizedBox(height: Gap.l),
        if (matches.isEmpty)
          EmptyState(
            icon: Icons.search_off,
            title: 'No department matches “${widget.search.text.trim()}”',
            message: 'Check the spelling, or look through the full list.',
            action: OutlinedButton(
              onPressed: () => setState(widget.search.clear),
              child: const Text('Show all departments'),
            ),
          )
        else
          for (final d in matches)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.s),
              child: Panel(
                onTap: () => widget.onPick(d),
                borderColor: widget.selected?.id == d.id
                    ? LesoColors.pine
                    : LesoColors.line,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.name, style: LesoText.subtitle),
                          const SizedBox(height: 2),
                          Text(d.treats, style: LesoText.small),
                        ],
                      ),
                    ),
                    const SizedBox(width: Gap.s),
                    const Icon(Icons.chevron_right, color: LesoColors.muted),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _DayStep extends StatelessWidget {
  const _DayStep({
    required this.department,
    required this.selected,
    required this.onSelect,
    required this.onChangeDepartment,
    required this.onContinue,
  });

  final Department department;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  final VoidCallback onChangeDepartment;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final picked = selected;
    final pickedState =
        picked == null ? null : store.availability(department.id, picked);
    final canContinue = pickedState?.canBook ?? false;

    return PageBody(
      maxWidth: 640,
      children: [
        const Text('Pick a day', style: LesoText.headline),
        const SizedBox(height: Gap.xs),
        Row(
          children: [
            Flexible(child: Text(department.name, style: LesoText.small)),
            TextButton(
              onPressed: onChangeDepartment,
              child: const Text('Change'),
            ),
          ],
        ),
        const SizedBox(height: Gap.s),
        Panel(
          child: DayCalendar(
            first: store.today,
            last: store.lastBookableDay,
            selected: picked,
            onSelect: onSelect,
            markFor: (day) =>
                markForAvailability(store.availability(department.id, day)),
          ),
        ),
        const SizedBox(height: Gap.m),
        const CalendarLegend(),
        const SizedBox(height: Gap.xl),
        if (picked != null && pickedState != null && canContinue)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.m),
            child: Notice(
              '${longDay(picked)}: ${pickedState.left} of ${pickedState.limit} tokens left.',
              tone: Tone.good,
            ),
          ),
        FilledButton(
          onPressed: canContinue ? onContinue : null,
          child: Text(picked == null ? 'Pick a day to continue' : 'Continue'),
        ),
      ],
    );
  }
}

class _ReviewStep extends StatelessWidget {
  const _ReviewStep({
    required this.department,
    required this.day,
    required this.error,
    required this.onBook,
    required this.onChangeDay,
  });

  final Department department;
  final DateTime day;
  final String? error;
  final Future<void> Function() onBook;
  final VoidCallback onChangeDay;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final profile = store.profile;
    final ahead = store
        .dayBookings(department.id, day)
        .where((b) => b.status == BookingStatus.queued)
        .length;

    return PageBody(
      maxWidth: 640,
      children: [
        const Text('Check and book', style: LesoText.headline),
        const SizedBox(height: Gap.l),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.s),
          child: Column(
            children: [
              DetailRow('Department', department.name),
              const Divider(),
              DetailRow('Where', department.room),
              const Divider(),
              DetailRow('Day', longDay(day)),
              const Divider(),
              DetailRow(
                'Queue',
                ahead == 0
                    ? 'You would be first in the queue'
                    : ahead == 1
                        ? '1 patient ahead of you'
                        : '$ahead patients ahead of you',
              ),
              if (profile != null) ...[
                const Divider(),
                DetailRow('Patient',
                    '${profile.name}, ${profile.age}, ${profile.gender}'),
                const Divider(),
                DetailRow('Phone', profile.phone),
              ],
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: onChangeDay,
            child: const Text('Change the day'),
          ),
        ),
        const SizedBox(height: Gap.s),
        if (error != null) ...[
          Notice(error!),
          const SizedBox(height: Gap.m),
        ],
        BusyButton(label: 'Book appointment', onPressed: onBook),
        const SizedBox(height: Gap.m),
        const Text(
          'You can cancel or move the appointment any time before you are called.',
          style: LesoText.small,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _Booked extends StatelessWidget {
  const _Booked({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    // The booking may have changed since it was made; show the latest.
    final current = store.bookingById(booking.id) ?? booking;
    return PageBody(
      maxWidth: 560,
      children: [
        const Row(
          children: [
            Icon(Icons.check_circle, color: LesoColors.pine, size: 32),
            SizedBox(width: Gap.m),
            Expanded(
              child: Text('Appointment booked', style: LesoText.headline),
            ),
          ],
        ),
        const SizedBox(height: Gap.s),
        const Text(
          'Here is your token. You will find it under Bookings whenever you need it.',
          style: LesoText.small,
        ),
        const SizedBox(height: Gap.xl),
        BookingTicket(booking: current),
        const SizedBox(height: Gap.xl),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
        const SizedBox(height: Gap.m),
        AddToCalendarButton(booking: current),
      ],
    );
  }
}

/// Lets a patient move a booking to another day in the same department.
class RescheduleScreen extends StatefulWidget {
  const RescheduleScreen({super.key, required this.booking});

  final Booking booking;

  @override
  State<RescheduleScreen> createState() => _RescheduleScreenState();
}

class _RescheduleScreenState extends State<RescheduleScreen> {
  DateTime? _day;
  String? _error;

  Future<void> _move() async {
    setState(() => _error = null);
    try {
      final moved = await StoreScope.read(context)
          .reschedule(widget.booking.id, _day!);
      if (mounted) Navigator.of(context).pop(moved);
    } on AppError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final department = departmentById(widget.booking.departmentId);
    final currentDay = parseDayKey(widget.booking.dayKey);
    final picked = _day;
    final state =
        picked == null ? null : store.availability(department.id, picked);

    return Scaffold(
      appBar: AppBar(title: const Text('Move appointment')),
      body: SafeArea(
        top: false,
        child: PageBody(
          maxWidth: 640,
          children: [
            const Text('Pick a new day', style: LesoText.headline),
            const SizedBox(height: Gap.xs),
            Text(
              '${department.name}. Currently ${longDay(currentDay)}, token ${widget.booking.token}.',
              style: LesoText.small,
            ),
            const SizedBox(height: Gap.l),
            Panel(
              child: DayCalendar(
                first: store.today,
                last: store.lastBookableDay,
                selected: picked,
                onSelect: (d) => setState(() {
                  _day = d;
                  _error = null;
                }),
                markFor: (day) => markForAvailability(
                    store.availability(department.id, day)),
              ),
            ),
            const SizedBox(height: Gap.m),
            const CalendarLegend(),
            const SizedBox(height: Gap.xl),
            if (picked != null && (state?.canBook ?? false))
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.m),
                child: Notice(
                  'You will give up token ${widget.booking.token} and get a new one for ${longDay(picked)}.',
                  tone: Tone.warn,
                ),
              ),
            if (_error != null) ...[
              Notice(_error!),
              const SizedBox(height: Gap.m),
            ],
            BusyButton(
              label: picked == null
                  ? 'Pick a day to continue'
                  : 'Move to ${shortDay(picked)}',
              onPressed: picked != null && (state?.canBook ?? false)
                  ? _move
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
