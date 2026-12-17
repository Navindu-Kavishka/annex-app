import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

// draw chore rotation wheel
class ChoreWheel extends StatelessWidget {
  const ChoreWheel({
    super.key,
    required this.names,
    required this.currentIndex,
    this.size = 200,
  });

  // names in rotation order
  final List<String> names;
  final int currentIndex;
  final double size;

  // build the wheel
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    // wrap current turn index
    final int index = names.isEmpty ? 0 : currentIndex % names.length;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          // painted ring of arcs
          CustomPaint(
            size: Size(size, size),
            painter: _WheelPainter(
              names: names,
              currentIndex: index,
              currentColour: scheme.primary,
              otherColour: scheme.surfaceContainerHighest,
              onColour: scheme.onPrimary,
              textColour: scheme.onSurfaceVariant,
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          // current person name in centre
          if (names.isNotEmpty)
            SizedBox(
              width: size * 0.42,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    names[index],
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// wheel painter
class _WheelPainter extends CustomPainter {
  _WheelPainter({
    required this.names,
    required this.currentIndex,
    required this.currentColour,
    required this.otherColour,
    required this.onColour,
    required this.textColour,
    required this.style,
  });

  // painter fields
  final List<String> names;
  final int currentIndex;
  final Color currentColour;
  final Color otherColour;
  final Color onColour;
  final Color textColour;
  final TextStyle? style;

  // draw the wheel
  @override
  void paint(Canvas canvas, Size size) {
    if (names.isEmpty) return;
    // ring measurements
    final Offset centre = Offset(size.width / 2, size.height / 2);
    final double outer = math.min(size.width, size.height) / 2;
    final double thickness = outer * 0.24;
    final double radius = outer - thickness / 2;
    final double sweep = (math.pi * 2) / names.length;
    // gap between arcs
    const double gap = 0.03;

    // one arc per person
    for (int i = 0; i < names.length; i += 1) {
      final bool current = i == currentIndex;
      final Paint paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = current ? thickness : thickness * 0.75
        ..strokeCap = StrokeCap.round
        ..color = current ? currentColour : otherColour;
      final Rect rect = Rect.fromCircle(center: centre, radius: radius);
      canvas.drawArc(
        rect,
        -math.pi / 2 + i * sweep + gap,
        sweep - gap * 2,
        false,
        paint,
      );

      // place label in arc
      final double middle = -math.pi / 2 + (i + 0.5) * sweep;
      final Offset labelAt = centre +
          Offset(math.cos(middle), math.sin(middle)) * (radius - thickness * 0.75);
      // draw the initial
      final TextPainter text = TextPainter(
        text: TextSpan(
          text: names[i].characters.first.toUpperCase(),
          style: (style ?? const TextStyle()).copyWith(
            color: current ? onColour : textColour,
            fontSize: current ? 18 : 14,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, labelAt - Offset(text.width / 2, text.height / 2));
    }
  }

  // repaint when inputs change
  @override
  bool shouldRepaint(_WheelPainter old) {
    return old.currentIndex != currentIndex ||
        old.currentColour != currentColour ||
        old.otherColour != otherColour ||
        old.textColour != textColour ||
        old.names.length != names.length ||
        !_sameNames(old.names, names);
  }

  // compare name lists
  static bool _sameNames(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i += 1) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
