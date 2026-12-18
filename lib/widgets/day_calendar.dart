import 'package:material_ui/material_ui.dart';

import '../data/dates.dart';
import '../theme/theme.dart';

/// How one day should look and behave in a [DayCalendar].
class DayMark {
  const DayMark({
    required this.caption,
    this.enabled = true,
    this.tone = DayTone.open,
    this.spoken,
  });

  /// A word or two under the date, like "12 left" or "Full".
  final String caption;
  final bool enabled;
  final DayTone tone;

  /// Longer wording for screen readers.
  final String? spoken;
}

enum DayTone { open, low, blocked, booked }

/// Month grids covering [first] to [last], Monday first.
class DayCalendar extends StatelessWidget {
  const DayCalendar({
    super.key,
    required this.first,
    required this.last,
    required this.selected,
    required this.onSelect,
    required this.markFor,
  });

  final DateTime first;
  final DateTime last;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  final DayMark Function(DateTime day) markFor;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final months = <DateTime>[];
    var cursor = DateTime(first.year, first.month);
    while (!cursor.isAfter(DateTime(last.year, last.month))) {
      months.add(cursor);
      cursor = DateTime(cursor.year, cursor.month + 1);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final name in _weekdays)
              Expanded(
                child: Center(
                  child: Text(name, style: LesoText.small.copyWith(fontSize: 13)),
                ),
              ),
          ],
        ),
        for (final month in months) ...[
          Padding(
            padding: const EdgeInsets.only(top: Gap.l, bottom: Gap.s),
            child: Text(monthTitle(month), style: LesoText.subtitle),
          ),
          _MonthGrid(
            month: month,
            first: first,
            last: last,
            selected: selected,
            onSelect: onSelect,
            markFor: markFor,
          ),
        ],
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.first,
    required this.last,
    required this.selected,
    required this.onSelect,
    required this.markFor,
  });

  final DateTime month;
  final DateTime first;
  final DateTime last;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  final DayMark Function(DateTime day) markFor;

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // Only draw the weeks that hold at least one bookable day.
    final cells = <DateTime?>[];
    final lead = DateTime(month.year, month.month, 1).weekday - 1;
    for (var i = 0; i < lead; i++) {
      cells.add(null);
    }
    for (var d = 1; d <= daysInMonth; d++) {
      cells.add(DateTime(month.year, month.month, d));
    }
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      final week = cells.sublist(i, i + 7);
      final hasBookable = week.any(
          (d) => d != null && !d.isBefore(first) && !d.isAfter(last));
      if (!hasBookable) continue;
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            for (final day in week)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: day == null || day.isBefore(first) || day.isAfter(last)
                      ? _OutsideCell(day)
                      : _DayCell(
                          day: day,
                          mark: markFor(day),
                          selected: selected != null && day == selected,
                          onTap: () => onSelect(day),
                        ),
                ),
              ),
          ],
        ),
      ));
    }
    return Column(children: rows);
  }
}

class _OutsideCell extends StatelessWidget {
  const _OutsideCell(this.day);
  final DateTime? day;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: day == null
          ? null
          : Center(
              child: ExcludeSemantics(
                child: Text(
                  '${day!.day}',
                  style: LesoText.body.copyWith(
                      color: LesoColors.muted.withValues(alpha: 0.45)),
                ),
              ),
            ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.mark,
    required this.selected,
    required this.onTap,
  });

  final DateTime day;
  final DayMark mark;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color background, number, caption, border;
    if (selected) {
      background = LesoColors.pine;
      number = Colors.white;
      caption = Colors.white;
      border = LesoColors.pine;
    } else {
      switch (mark.tone) {
        case DayTone.open:
          background = LesoColors.paper;
          number = LesoColors.ink;
          caption = LesoColors.pine;
          border = LesoColors.line;
        case DayTone.low:
          background = LesoColors.amberWash;
          number = LesoColors.ink;
          caption = LesoColors.amberInk;
          border = LesoColors.amberWash;
        case DayTone.blocked:
          background = Colors.transparent;
          number = LesoColors.muted;
          caption = LesoColors.muted;
          border = Colors.transparent;
        case DayTone.booked:
          background = LesoColors.leaf;
          number = LesoColors.pine;
          caption = LesoColors.pine;
          border = LesoColors.leaf;
      }
    }

    final cell = Container(
      height: 58,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${day.day}',
            style: LesoText.subtitle.copyWith(
              color: number,
              height: 1.1,
              decoration: mark.tone == DayTone.blocked && !selected
                  ? TextDecoration.lineThrough
                  : null,
              decorationColor: LesoColors.muted,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              mark.caption,
              maxLines: 1,
              style: LesoText.small.copyWith(
                fontSize: 11.5,
                height: 1.1,
                color: caption,
              ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: mark.enabled,
      enabled: mark.enabled,
      selected: selected,
      label: '${longDay(day)}, ${mark.spoken ?? mark.caption}',
      excludeSemantics: true,
      child: mark.enabled
          ? InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: cell,
            )
          : cell,
    );
  }
}
