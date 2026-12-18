import 'package:material_ui/material_ui.dart';

import '../../data/dates.dart';
import '../../data/models.dart';
import '../../theme/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/shell.dart';
import 'desk_tab.dart';
import 'limits_tab.dart';

/// The hospital side: run today's queue, look up bookings, set daily limits.
class StaffShell extends StatefulWidget {
  const StaffShell({super.key});

  @override
  State<StaffShell> createState() => _StaffShellState();
}

class _StaffShellState extends State<StaffShell> {
  int _tab = 0;
  String _departmentId = kDepartments.first.id;

  Future<void> _pickDepartment() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _DepartmentSheet(current: _departmentId),
    );
    if (picked != null && mounted) setState(() => _departmentId = picked);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final department = departmentById(_departmentId);
    final body = switch (_tab) {
      0 => DeskTab(department: department, onPickDepartment: _pickDepartment),
      1 => AppointmentsTab(
          department: department, onPickDepartment: _pickDepartment),
      _ => LimitsTab(department: department, onPickDepartment: _pickDepartment),
    };
    return AppShell(
      destinations: const [
        ShellDestination('Desk', Icons.campaign_outlined, Icons.campaign),
        ShellDestination(
            'Bookings', Icons.list_alt_outlined, Icons.list_alt),
        ShellDestination('Limits', Icons.tune_outlined, Icons.tune),
      ],
      index: _tab,
      onSelect: (i) => setState(() => _tab = i),
      roleLabel: 'Hospital staff',
      email: store.account?.email ?? '',
      onSignOut: () => StoreScope.read(context).signOut(),
      body: body,
    );
  }
}

/// Page title with the department switcher under it.
class DepartmentHeader extends StatelessWidget {
  const DepartmentHeader({
    super.key,
    required this.title,
    required this.department,
    required this.onPickDepartment,
    this.detail,
  });

  final String title;
  final Department department;
  final VoidCallback onPickDepartment;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: LesoText.headline),
        if (detail != null) ...[
          const SizedBox(height: Gap.xs),
          Text(detail!, style: LesoText.small),
        ],
        const SizedBox(height: Gap.m),
        Semantics(
          button: true,
          label: 'Department: ${department.name}. Change department',
          excludeSemantics: true,
          child: Material(
            color: LesoColors.paper,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: LesoColors.line, width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPickDepartment,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Gap.l, vertical: Gap.m),
                child: Row(
                  children: [
                    const Icon(Icons.local_hospital_outlined,
                        color: LesoColors.pine, size: 20),
                    const SizedBox(width: Gap.m),
                    Expanded(
                      child: Text(
                        department.name,
                        style: LesoText.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: Gap.s),
                    Text('Change',
                        style: LesoText.label.copyWith(color: LesoColors.pine)),
                    const Icon(Icons.expand_more, color: LesoColors.pine),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DepartmentSheet extends StatelessWidget {
  const _DepartmentSheet({required this.current});

  final String current;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.xl),
        children: [
          const Text('Choose a department', style: LesoText.title),
          const SizedBox(height: Gap.m),
          for (final d in kDepartments)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.s),
              child: Panel(
                onTap: () => Navigator.of(context).pop(d.id),
                borderColor:
                    d.id == current ? LesoColors.pine : LesoColors.line,
                color: d.id == current ? LesoColors.leaf : LesoColors.paper,
                padding: const EdgeInsets.symmetric(
                    horizontal: Gap.l, vertical: Gap.m),
                child: Row(
                  children: [
                    Expanded(child: Text(d.name, style: LesoText.subtitle)),
                    const SizedBox(width: Gap.m),
                    Text(
                      '${store.waitingToday(d.id).length} waiting',
                      style: LesoText.small,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A round badge holding a queue token.
class TokenBadge extends StatelessWidget {
  const TokenBadge(this.token, {super.key, this.muted = false});

  final int token;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: muted ? LesoColors.mist : LesoColors.leaf,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        token.toString().padLeft(2, '0'),
        style: TextStyle(
          fontFamily: LesoFonts.display,
          fontWeight: FontWeight.w700,
          fontSize: 18,
          color: muted ? LesoColors.muted : LesoColors.pine,
        ),
      ),
    );
  }
}

/// Everything the desk knows about one patient's booking.
void showPatientSheet(BuildContext context, Booking booking) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (context) {
      final store = StoreScope.of(context);
      final latest = store.bookingById(booking.id) ?? booking;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Gap.xl, 0, Gap.xl, Gap.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  TokenBadge(latest.token),
                  const SizedBox(width: Gap.m),
                  Expanded(
                    child: Text(latest.patientName, style: LesoText.title),
                  ),
                  statusPill(latest, missed: store.wasMissed(latest)),
                ],
              ),
              const SizedBox(height: Gap.m),
              DetailRow('Age', '${latest.patientAge}'),
              const Divider(),
              DetailRow('Gender', latest.patientGender),
              const Divider(),
              DetailRow('Phone', latest.patientPhone),
              const Divider(),
              DetailRow('Department', departmentById(latest.departmentId).name),
              const Divider(),
              DetailRow('Day', longDay(parseDayKey(latest.dayKey))),
              if (latest.email.isNotEmpty) ...[
                const Divider(),
                DetailRow('Email', latest.email),
              ],
              const SizedBox(height: Gap.l),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Every booking for the chosen department on one day.
class AppointmentsTab extends StatefulWidget {
  const AppointmentsTab({
    super.key,
    required this.department,
    required this.onPickDepartment,
  });

  final Department department;
  final VoidCallback onPickDepartment;

  @override
  State<AppointmentsTab> createState() => _AppointmentsTabState();
}

class _AppointmentsTabState extends State<AppointmentsTab> {
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final day = addDays(store.today, _offset);
    final bookings = store.dayBookings(widget.department.id, day);
    final active = bookings.where((b) => b.isActive).length;
    final limit = store.limitFor(widget.department.id, day);
    final closed = day.weekday == DateTime.sunday;

    return PageBody(
      maxWidth: 760,
      children: [
        DepartmentHeader(
          title: 'Bookings',
          department: widget.department,
          onPickDepartment: widget.onPickDepartment,
        ),
        const SizedBox(height: Gap.l),
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 30,
            separatorBuilder: (_, _) => const SizedBox(width: Gap.s),
            itemBuilder: (context, i) {
              final d = addDays(store.today, i);
              final selected = i == _offset;
              return Semantics(
                button: true,
                selected: selected,
                label: longDay(d),
                excludeSemantics: true,
                child: Material(
                  color: selected ? LesoColors.pine : LesoColors.paper,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                        color: selected ? LesoColors.pine : LesoColors.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => setState(() => _offset = i),
                    child: SizedBox(
                      width: 64,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            i == 0 ? 'Today' : shortDay(d).split(' ').first,
                            style: LesoText.small.copyWith(
                              fontSize: 13,
                              color:
                                  selected ? Colors.white : LesoColors.muted,
                            ),
                          ),
                          Text(
                            '${d.day}',
                            style: LesoText.subtitle.copyWith(
                              fontSize: 18,
                              color: selected ? Colors.white : LesoColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: Gap.l),
        Row(
          children: [
            Expanded(child: Text(longDay(day), style: LesoText.subtitle)),
            if (!closed)
              Pill('$active of $limit booked',
                  tone: active >= limit ? Tone.warn : Tone.good),
          ],
        ),
        const SizedBox(height: Gap.m),
        if (closed)
          const EmptyState(
            icon: Icons.door_front_door_outlined,
            title: 'Closed on Sundays',
            message: 'Outpatient desks open Monday to Saturday.',
          )
        else if (bookings.isEmpty)
          const EmptyState(
            icon: Icons.event_note_outlined,
            title: 'No bookings for this day',
            message: 'Bookings appear here as soon as patients make them.',
          )
        else
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < bookings.length; i++) ...[
                  if (i > 0) const Divider(),
                  PatientRow(
                    booking: bookings[i],
                    onTap: () => showPatientSheet(context, bookings[i]),
                    trailing: statusPill(bookings[i],
                        missed: store.wasMissed(bookings[i])),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// One patient in a desk list: token, name, and something on the right.
class PatientRow extends StatelessWidget {
  const PatientRow({
    super.key,
    required this.booking,
    required this.onTap,
    this.trailing,
    this.note,
  });

  final Booking booking;
  final VoidCallback onTap;
  final Widget? trailing;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final inactive = booking.status == BookingStatus.cancelled ||
        booking.status == BookingStatus.seen;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.m),
        child: Row(
          children: [
            TokenBadge(booking.token, muted: inactive),
            const SizedBox(width: Gap.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.patientName,
                    style: LesoText.subtitle.copyWith(
                      color: inactive ? LesoColors.muted : LesoColors.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    note ?? '${booking.patientAge}, ${booking.patientGender}',
                    style: LesoText.small,
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Gap.s),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
