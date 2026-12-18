import 'package:material_ui/material_ui.dart';

import '../../data/dates.dart';
import '../../data/models.dart';
import '../../theme/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/shell.dart';
import '../../widgets/ticket.dart';
import 'staff_shell.dart';

String _pad(int token) => token.toString().padLeft(2, '0');

/// Today's queue for one department: who is in, who is next, who is on hold.
class DeskTab extends StatelessWidget {
  const DeskTab({
    super.key,
    required this.department,
    required this.onPickDepartment,
  });

  final Department department;
  final VoidCallback onPickDepartment;

  Future<void> _callNext(BuildContext context) async {
    final store = StoreScope.read(context);
    final finished = store.servingToday(department.id);
    try {
      final next = await store.callNext(department.id);
      if (!context.mounted) return;
      final parts = [
        if (finished != null) 'Token ${_pad(finished.token)} finished.',
        if (next != null)
          'Token ${_pad(next.token)} called.'
        else
          'Nobody else is waiting.',
      ];
      showToast(context, parts.join(' '));
    } on AppError catch (e) {
      if (context.mounted) showToast(context, e.message);
    }
  }

  Future<void> _hold(BuildContext context) async {
    final store = StoreScope.read(context);
    final current = store.servingToday(department.id);
    try {
      final next = await store.holdCurrent(department.id);
      if (!context.mounted || current == null) return;
      showToast(
        context,
        'Token ${_pad(current.token)} put on hold. '
        '${next == null ? 'Nobody else is waiting.' : 'Token ${_pad(next.token)} called.'}',
      );
    } on AppError catch (e) {
      if (context.mounted) showToast(context, e.message);
    }
  }

  Future<void> _return(BuildContext context, Booking booking) async {
    try {
      await StoreScope.read(context).returnToQueue(booking.id);
      if (context.mounted) {
        showToast(context,
            'Token ${_pad(booking.token)} is back in the queue and will be called next.');
      }
    } on AppError catch (e) {
      if (context.mounted) showToast(context, e.message);
    }
  }

  Future<void> _setDelay(BuildContext context, int minutes) async {
    try {
      await StoreScope.read(context).setDelay(department.id, minutes);
      if (context.mounted) {
        showToast(
          context,
          minutes == 0
              ? 'Patients now see the desk as on time.'
              : 'Patients now see a $minutes minute delay.',
        );
      }
    } on AppError catch (e) {
      if (context.mounted) showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final header = DepartmentHeader(
      title: "Today's queue",
      detail: longDay(store.today),
      department: department,
      onPickDepartment: onPickDepartment,
    );

    if (store.today.weekday == DateTime.sunday) {
      return PageBody(
        maxWidth: 760,
        children: [
          header,
          const SizedBox(height: Gap.xl),
          const EmptyState(
            icon: Icons.door_front_door_outlined,
            title: 'Closed on Sundays',
            message:
                'There is no queue to run today. Bookings and limits for other days are still open.',
          ),
        ],
      );
    }

    final serving = store.servingToday(department.id);
    final waiting = store.waitingToday(department.id);
    final held = store.heldToday(department.id);
    final seen = store.seenToday(department.id);
    final delay = store.delayFor(department.id, store.today);

    final String callLabel;
    if (serving == null) {
      callLabel = waiting.isEmpty ? 'Nobody is waiting' : 'Call first patient';
    } else {
      callLabel = waiting.isEmpty ? 'Finish this visit' : 'Call next patient';
    }

    final board = <Widget>[
      ServingBoard(
        large: true,
        token: serving?.token,
        idleText: waiting.isEmpty ? 'Queue is empty' : 'Nobody called yet',
        caption: serving == null
            ? null
            : '${serving.patientName}, ${serving.patientAge}, ${serving.patientGender}',
      ),
      const SizedBox(height: Gap.l),
      BusyButton(
        label: callLabel,
        icon: Icons.campaign_outlined,
        onPressed: serving == null && waiting.isEmpty
            ? null
            : () => _callNext(context),
      ),
      const SizedBox(height: Gap.m),
      BusyButton(
        label: 'Not here, put on hold',
        icon: Icons.pause_circle_outline,
        kind: BusyButtonKind.outlined,
        onPressed: serving == null ? null : () => _hold(context),
      ),
      const SizedBox(height: Gap.l),
      Wrap(
        spacing: Gap.s,
        runSpacing: Gap.s,
        children: [
          Pill('${waiting.length} waiting', tone: Tone.good),
          Pill('$seen seen'),
          Pill('${held.length} on hold',
              tone: held.isEmpty ? Tone.neutral : Tone.warn),
        ],
      ),
      const SizedBox(height: Gap.xl),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Running late?', style: LesoText.subtitle),
            const SizedBox(height: 2),
            const Text(
              'Patients see this on their token and their time moves with it.',
              style: LesoText.small,
            ),
            const SizedBox(height: Gap.m),
            Wrap(
              spacing: Gap.s,
              runSpacing: Gap.s,
              children: [
                for (final minutes in const [0, 15, 30, 45, 60])
                  ChoiceChip(
                    label: Text(minutes == 0 ? 'On time' : '$minutes min'),
                    selected: delay == minutes,
                    showCheckmark: false,
                    selectedColor: LesoColors.pine,
                    backgroundColor: LesoColors.paper,
                    side: BorderSide(
                        color: delay == minutes
                            ? LesoColors.pine
                            : LesoColors.line),
                    labelStyle: LesoText.label.copyWith(
                      color:
                          delay == minutes ? Colors.white : LesoColors.ink,
                    ),
                    onSelected: (_) => _setDelay(context, minutes),
                  ),
              ],
            ),
          ],
        ),
      ),
    ];

    final lists = <Widget>[
      const Text('Up next', style: LesoText.subtitle),
      const SizedBox(height: Gap.m),
      if (waiting.isEmpty)
        const Panel(
          child: Text('Nobody is waiting.', style: LesoText.small),
        )
      else
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < waiting.length; i++) ...[
                if (i > 0) const Divider(),
                PatientRow(
                  booking: waiting[i],
                  onTap: () => showPatientSheet(context, waiting[i]),
                  note: waiting[i].returnedAt != null
                      ? 'Back from hold, called next'
                      : null,
                  trailing: i == 0 ? const Pill('Next', tone: Tone.good) : null,
                ),
              ],
            ],
          ),
        ),
      const SizedBox(height: Gap.xl),
      const Text('On hold', style: LesoText.subtitle),
      const SizedBox(height: Gap.m),
      if (held.isEmpty)
        const Panel(
          child: Text(
            'Nobody is on hold. Patients who are not there when called wait here until they arrive.',
            style: LesoText.small,
          ),
        )
      else
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < held.length; i++) ...[
                if (i > 0) const Divider(),
                PatientRow(
                  booking: held[i],
                  onTap: () => showPatientSheet(context, held[i]),
                  trailing: TextButton(
                    onPressed: () => _return(context, held[i]),
                    child: const Text('Return to queue'),
                  ),
                ),
              ],
            ],
          ),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 860;
        return PageBody(
          maxWidth: twoColumns ? 1080 : 640,
          children: [
            header,
            const SizedBox(height: Gap.xl),
            if (twoColumns)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: board,
                    ),
                  ),
                  const SizedBox(width: Gap.xxl),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: lists,
                    ),
                  ),
                ],
              )
            else ...[
              ...board,
              const SizedBox(height: Gap.xl),
              ...lists,
            ],
          ],
        );
      },
    );
  }
}
