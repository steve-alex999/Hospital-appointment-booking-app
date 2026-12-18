import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../theme/theme.dart';

/// The wordmark: an amber token lamp and the name.
class LesoMark extends StatelessWidget {
  const LesoMark({super.key, this.onDark = false, this.size = 28});

  final bool onDark;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Leso',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size * 0.42,
            height: size * 0.42,
            decoration: const BoxDecoration(
              color: LesoColors.amber,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: size * 0.28),
          Text(
            'leso',
            style: TextStyle(
              fontFamily: LesoFonts.display,
              fontWeight: FontWeight.w800,
              fontSize: size,
              height: 1,
              letterSpacing: -0.6,
              color: onDark ? Colors.white : LesoColors.deepPine,
            ),
          ),
        ],
      ),
    );
  }
}

/// A white surface with a hairline border.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.l),
    this.color = LesoColors.paper,
    this.borderColor = LesoColors.line,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: borderColor),
    );
    return Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

/// Scrollable page content, centred and capped at a readable width.
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.children,
    this.maxWidth = 720,
  });

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= kWideLayout;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        wide ? Gap.xxl : Gap.l,
        wide ? Gap.xxl : Gap.l,
        wide ? Gap.xxl : Gap.l,
        Gap.huge,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// What to show when a list has nothing in it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: Gap.xl, vertical: Gap.xxl),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: LesoColors.leaf,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: LesoColors.pine, size: 28),
          ),
          const SizedBox(height: Gap.l),
          Text(title, style: LesoText.title, textAlign: TextAlign.center),
          const SizedBox(height: Gap.s),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(message,
                style: LesoText.small, textAlign: TextAlign.center),
          ),
          if (action != null) ...[
            const SizedBox(height: Gap.xl),
            action!,
          ],
        ],
      ),
    );
  }
}

enum BusyButtonKind { filled, outlined, danger }

/// A button that shows it is working and ignores taps until it is done.
class BusyButton extends StatefulWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = BusyButtonKind.filled,
    this.expand = true,
    this.showProgress = true,
  });

  /// Turn off for buttons that open a dialog or another screen first, so a
  /// spinner is not left turning behind it.
  final bool showProgress;
  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;
  final BusyButtonKind kind;
  final bool expand;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    if (_busy || widget.onPressed == null) return;
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _spinning => _busy && widget.showProgress;

  @override
  Widget build(BuildContext context) {
    final foreground = switch (widget.kind) {
      BusyButtonKind.filled => Colors.white,
      BusyButtonKind.outlined => LesoColors.pine,
      BusyButtonKind.danger => LesoColors.rose,
    };
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_spinning)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: foreground),
          )
        else if (widget.icon != null)
          Icon(widget.icon, size: 20),
        if (_spinning || widget.icon != null) const SizedBox(width: 10),
        Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
      ],
    );
    final onPressed = widget.onPressed == null ? null : _run;
    final Widget button = switch (widget.kind) {
      BusyButtonKind.filled => FilledButton(onPressed: onPressed, child: child),
      BusyButtonKind.outlined =>
        OutlinedButton(onPressed: onPressed, child: child),
      BusyButtonKind.danger => OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: LesoColors.rose,
            side: const BorderSide(color: LesoColors.rose, width: 1.5),
          ),
          child: child,
        ),
    };
    return widget.expand
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}

enum Tone { neutral, good, warn, bad, strong }

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tone = Tone.neutral, this.icon});

  final String text;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      Tone.neutral => (LesoColors.mist, LesoColors.muted),
      Tone.good => (LesoColors.leaf, LesoColors.pine),
      Tone.warn => (LesoColors.amberWash, LesoColors.amberInk),
      Tone.bad => (LesoColors.roseWash, LesoColors.rose),
      Tone.strong => (LesoColors.deepPine, LesoColors.amber),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: LesoText.label.copyWith(fontSize: 13, color: foreground),
          ),
        ],
      ),
    );
  }
}

/// The pill for a booking, in the words a patient or desk clerk would use.
Pill statusPill(Booking booking, {required bool missed}) {
  if (missed) return const Pill('Missed', tone: Tone.bad);
  return switch (booking.status) {
    BookingStatus.queued => const Pill('In the queue', tone: Tone.good),
    BookingStatus.serving => const Pill('With the doctor', tone: Tone.strong),
    BookingStatus.seen => const Pill('Seen', tone: Tone.neutral),
    BookingStatus.held => const Pill('On hold', tone: Tone.warn),
    BookingStatus.cancelled => const Pill('Cancelled', tone: Tone.bad),
  };
}

/// An inline message: something went wrong, or something to know.
class Notice extends StatelessWidget {
  const Notice(this.message, {super.key, this.tone = Tone.bad, this.action});

  final String message;
  final Tone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, icon) = switch (tone) {
      Tone.bad => (LesoColors.roseWash, LesoColors.rose, Icons.error_outline),
      Tone.warn => (
          LesoColors.amberWash,
          LesoColors.amberInk,
          Icons.schedule_outlined
        ),
      Tone.good => (
          LesoColors.leaf,
          LesoColors.pine,
          Icons.check_circle_outline
        ),
      _ => (LesoColors.paper, LesoColors.muted, Icons.info_outline),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(Gap.m),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: foreground),
            const SizedBox(width: Gap.s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: LesoText.small.copyWith(
                        color: tone == Tone.neutral
                            ? LesoColors.ink
                            : foreground),
                  ),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Asks before doing something that matters. Returns true to go ahead.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Go back',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Text(message),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: LesoColors.rose)
              : null,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// A label and its value on one line, for detail lists.
class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 112, child: Text(label, style: LesoText.small)),
          Expanded(child: Text(value, style: LesoText.subtitle)),
        ],
      ),
    );
  }
}
