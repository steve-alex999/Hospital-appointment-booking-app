import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/dates.dart';
import '../../data/models.dart';
import '../../theme/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/day_calendar.dart';
import '../../widgets/shell.dart';
import 'staff_shell.dart';

/// Set how many patients a department sees on each day.
class LimitsTab extends StatefulWidget {
  const LimitsTab({
    super.key,
    required this.department,
    required this.onPickDepartment,
  });

  final Department department;
  final VoidCallback onPickDepartment;

  @override
  State<LimitsTab> createState() => _LimitsTabState();
}

class _LimitsTabState extends State<LimitsTab> {
  final _formKey = GlobalKey<FormState>();
  final _limit = TextEditingController();
  DateTime? _day;

  @override
  void didUpdateWidget(LimitsTab old) {
    super.didUpdateWidget(old);
    if (old.department.id != widget.department.id && _day != null) {
      _limit.text =
          '${StoreScope.read(context).limitFor(widget.department.id, _day!)}';
    }
  }

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  void _select(DateTime day) {
    setState(() {
      _day = day;
      _limit.text =
          '${StoreScope.read(context).limitFor(widget.department.id, day)}';
    });
  }

  void _nudge(int by) {
    final current = int.tryParse(_limit.text) ?? 0;
    setState(() => _limit.text = '${(current + by).clamp(0, 300)}');
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final day = _day!;
    try {
      await StoreScope.read(context)
          .setLimit(widget.department.id, day, int.parse(_limit.text));
      if (mounted) showToast(context, 'Limit saved for ${shortDay(day)}');
    } on AppError catch (e) {
      if (mounted) showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final id = widget.department.id;
    final day = _day;

    final calendar = Panel(
      child: DayCalendar(
        first: store.today,
        last: store.lastBookableDay,
        selected: day,
        onSelect: _select,
        markFor: (d) {
          if (d.weekday == DateTime.sunday) {
            return const DayMark(
              caption: 'Closed',
              enabled: false,
              tone: DayTone.blocked,
              spoken: 'desks closed',
            );
          }
          final booked = store.bookedCount(id, d);
          final limit = store.limitFor(id, d);
          return DayMark(
            caption: '$booked/$limit',
            tone: booked >= limit ? DayTone.low : DayTone.open,
            spoken: '$booked booked, limit $limit',
          );
        },
      ),
    );

    Widget editor() {
      if (day == null) {
        return const EmptyState(
          icon: Icons.touch_app_outlined,
          title: 'Pick a day',
          message:
              'Each date shows booked patients against the limit. Choose one to change its limit.',
        );
      }
      final booked = store.bookedCount(id, day);
      final typed = int.tryParse(_limit.text);
      return Panel(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(longDay(day), style: LesoText.title),
              const SizedBox(height: Gap.xs),
              Text(
                booked == 1
                    ? '1 patient booked so far'
                    : '$booked patients booked so far',
                style: LesoText.small,
              ),
              const SizedBox(height: Gap.l),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StepButton(
                    icon: Icons.remove,
                    tooltip: 'One fewer',
                    onPressed: () => _nudge(-1),
                  ),
                  const SizedBox(width: Gap.s),
                  Expanded(
                    child: TextFormField(
                      controller: _limit,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      onChanged: (_) => setState(() {}),
                      onFieldSubmitted: (_) => _save(),
                      decoration: const InputDecoration(
                        labelText: 'Patients per day',
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null) return 'Enter a number';
                        if (n > 300) return 'Enter 300 or fewer';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: Gap.s),
                  _StepButton(
                    icon: Icons.add,
                    tooltip: 'One more',
                    onPressed: () => _nudge(1),
                  ),
                ],
              ),
              if (typed != null && typed < booked) ...[
                const SizedBox(height: Gap.m),
                Notice(
                  '$booked patients are already booked. They keep their tokens, and no new bookings will be taken.',
                  tone: Tone.warn,
                ),
              ],
              const SizedBox(height: Gap.l),
              BusyButton(label: 'Save limit', onPressed: _save),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 860;
        return PageBody(
          maxWidth: twoColumns ? 1080 : 640,
          children: [
            DepartmentHeader(
              title: 'Daily limits',
              detail: 'How many patients this department sees each day.',
              department: widget.department,
              onPickDepartment: widget.onPickDepartment,
            ),
            const SizedBox(height: Gap.xl),
            if (twoColumns)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: calendar),
                  const SizedBox(width: Gap.xxl),
                  Expanded(flex: 5, child: editor()),
                ],
              )
            else ...[
              calendar,
              const SizedBox(height: Gap.l),
              editor(),
            ],
          ],
        );
      },
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      height: 54,
      child: IconButton.outlined(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: LesoColors.paper,
          foregroundColor: LesoColors.pine,
          side: const BorderSide(color: LesoColors.line, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(icon),
      ),
    );
  }
}
