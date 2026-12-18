import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

const double _notch = 11;
const double _corner = 20;

/// A paper queue slip: details on top, a tear line, the token underneath.
class Ticket extends StatelessWidget {
  const Ticket({
    super.key,
    required this.top,
    required this.bottom,
    this.onTap,
    this.semanticLabel,
  });

  final Widget top;
  final Widget bottom;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final slip = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          painter: const _SlipPainter(_SlipPart.top),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.xl, Gap.xl, Gap.m),
            child: top,
          ),
        ),
        const SizedBox(
          height: _notch * 2,
          child: CustomPaint(painter: _SlipPainter(_SlipPart.tear)),
        ),
        CustomPaint(
          painter: const _SlipPainter(_SlipPart.bottom),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.m, Gap.xl, Gap.xl),
            child: bottom,
          ),
        ),
      ],
    );
    if (onTap == null) {
      return Semantics(container: true, label: semanticLabel, child: slip);
    }
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_corner),
        child: slip,
      ),
    );
  }
}

enum _SlipPart { top, tear, bottom }

class _SlipPainter extends CustomPainter {
  const _SlipPainter(this.part);

  final _SlipPart part;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = LesoColors.paper;
    final stroke = Paint()
      ..color = LesoColors.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final w = size.width, h = size.height;

    switch (part) {
      case _SlipPart.top:
        final outline = Path()
          ..moveTo(0, h)
          ..lineTo(0, _corner)
          ..arcToPoint(const Offset(_corner, 0),
              radius: const Radius.circular(_corner))
          ..lineTo(w - _corner, 0)
          ..arcToPoint(Offset(w, _corner),
              radius: const Radius.circular(_corner))
          ..lineTo(w, h);
        canvas.drawPath(Path.from(outline)..close(), fill);
        // Overlap the tear strip a little so no hairline shows between them.
        canvas.drawRect(Rect.fromLTRB(4, h - 1, w - 4, h + 0.75), fill);
        canvas.drawPath(outline, stroke);
      case _SlipPart.bottom:
        final outline = Path()
          ..moveTo(0, 0)
          ..lineTo(0, h - _corner)
          ..arcToPoint(Offset(_corner, h),
              radius: const Radius.circular(_corner), clockwise: false)
          ..lineTo(w - _corner, h)
          ..arcToPoint(Offset(w, h - _corner),
              radius: const Radius.circular(_corner), clockwise: false)
          ..lineTo(w, 0);
        canvas.drawPath(Path.from(outline)..close(), fill);
        canvas.drawRect(Rect.fromLTRB(4, -0.75, w - 4, 1), fill);
        canvas.drawPath(outline, stroke);
      case _SlipPart.tear:
        final left = Path()
          ..moveTo(0, 0)
          ..arcToPoint(Offset(0, h), radius: const Radius.circular(_notch));
        final right = Path()
          ..moveTo(w, 0)
          ..arcToPoint(Offset(w, h),
              radius: const Radius.circular(_notch), clockwise: false);
        final body = Path()
          ..moveTo(0, 0)
          ..arcToPoint(Offset(0, h), radius: const Radius.circular(_notch))
          ..lineTo(w, h)
          ..arcToPoint(Offset(w, 0), radius: const Radius.circular(_notch))
          ..close();
        canvas.drawPath(body, fill);
        canvas.drawPath(left, stroke);
        canvas.drawPath(right, stroke);
        // The perforation.
        const dash = 6.0, gap = 5.0;
        var x = _notch + 8;
        final y = h / 2;
        while (x < w - _notch - 8) {
          canvas.drawLine(
              Offset(x, y), Offset((x + dash).clamp(0, w - _notch - 8), y), stroke);
          x += dash + gap;
        }
    }
  }

  @override
  bool shouldRepaint(_SlipPainter old) => old.part != part;
}

/// The big number on a slip.
class TokenNumber extends StatelessWidget {
  const TokenNumber(this.token, {super.key, this.size = 76, this.muted = false});

  final int token;
  final double size;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Token', style: LesoText.small),
        Text(
          token.toString().padLeft(2, '0'),
          style: TextStyle(
            fontFamily: LesoFonts.display,
            fontWeight: FontWeight.w800,
            fontSize: size,
            height: 1,
            letterSpacing: -2,
            color: muted ? LesoColors.muted : LesoColors.pine,
          ),
        ),
      ],
    );
  }
}

/// The dark "now serving" board with its amber number.
class ServingBoard extends StatelessWidget {
  const ServingBoard({
    super.key,
    required this.token,
    this.caption,
    this.large = false,
    this.idleText = 'Not started',
  });

  final int? token;
  final String? caption;
  final bool large;
  final String idleText;

  @override
  Widget build(BuildContext context) {
    final number = token;
    return Semantics(
      container: true,
      label: number == null
          ? 'Now serving: $idleText'
          : 'Now serving token $number${caption == null ? '' : ', $caption'}',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: large ? Gap.xl : Gap.l,
          vertical: large ? Gap.xl : Gap.m,
        ),
        decoration: BoxDecoration(
          color: LesoColors.deepPine,
          borderRadius: BorderRadius.circular(large ? 20 : 14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: number == null
                        ? Colors.white.withValues(alpha: 0.35)
                        : LesoColors.amber,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Now serving',
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: LesoText.small.copyWith(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: large ? 16 : 13,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: large ? Gap.s : 2),
            Text(
              number == null ? idleText : number.toString().padLeft(2, '0'),
              style: TextStyle(
                fontFamily: LesoFonts.display,
                fontWeight: FontWeight.w800,
                fontSize: number == null
                    ? (large ? 34 : 20)
                    : (large ? 112 : 40),
                height: number == null ? 1.3 : 1,
                letterSpacing: number == null ? -0.3 : -2,
                color: number == null
                    ? Colors.white.withValues(alpha: 0.9)
                    : LesoColors.amber,
              ),
            ),
            if (caption != null) ...[
              SizedBox(height: large ? Gap.s : 2),
              Text(
                caption!,
                style: (large ? LesoText.subtitle : LesoText.small)
                    .copyWith(color: Colors.white),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
