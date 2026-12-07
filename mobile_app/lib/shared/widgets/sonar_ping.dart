import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Three sonar rings that go out once from behind [child], the way the
/// app says "we measured this for you" (used behind the match score).
/// Plays once when shown; nothing moves when motion is reduced.
class SonarPing extends StatefulWidget {
  const SonarPing({super.key, required this.child, this.size = 72});

  final Widget child;

  /// Diameter of the rings when they start; they grow to twice this.
  final double size;

  @override
  State<SonarPing> createState() => _SonarPingState();
}

class _SonarPingState extends State<SonarPing>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _c.value = 1;
    } else if (_c.value == 0 && !_c.isAnimating) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.center,
    children: [
      Positioned.fill(
        child: IgnorePointer(
          child: OverflowBox(
            maxWidth: widget.size * 2,
            maxHeight: widget.size * 2,
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size.square(widget.size * 2),
                painter: _RingsPainter(_c, AppColors.teal),
              ),
            ),
          ),
        ),
      ),
      widget.child,
    ],
  );
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.t, this.color) : super(repaint: t);

  final Animation<double> t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final base = size.shortestSide / 4;
    for (var i = 0; i < 3; i++) {
      // Each ring starts a little after the one before it.
      final p = ((t.value - i * 0.18) / 0.64).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final eased = Curves.easeOutCubic.transform(p);
      canvas.drawCircle(
        c,
        base * (1 + eased),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.6 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.color != color;
}
