import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Switches theme with a tide: the new background spreads out in a circle
/// from [from] (a global point) until it covers the screen, [change] runs
/// underneath, then the water clears. Without motion it just changes.
void nightTide(
  BuildContext context, {
  required Offset from,
  required Color color,
  required VoidCallback change,
}) {
  final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (still || overlay == null) {
    change();
    return;
  }
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Tide(
      from: from,
      color: color,
      change: change,
      done: () {
        entry.remove();
        entry.dispose();
      },
    ),
  );
  overlay.insert(entry);
}

class _Tide extends StatefulWidget {
  const _Tide({
    required this.from,
    required this.color,
    required this.change,
    required this.done,
  });

  final Offset from;
  final Color color;
  final VoidCallback change;
  final VoidCallback done;

  @override
  State<_Tide> createState() => _TideState();
}

class _TideState extends State<_Tide> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
  );
  static const _covered = 0.6;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_changed && _c.value >= _covered) {
        _changed = true;
        widget.change();
      }
    });
    _c.forward().whenComplete(() {
      if (mounted) widget.done();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final from = widget.from;
    final cover = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((c) => (c - from).distance).reduce(math.max);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final t = _c.value;
          final grow = Curves.easeInCubic.transform(
            (t / _covered).clamp(0.0, 1.0),
          );
          final fade = t <= _covered + 0.05
              ? 1.0
              : 1 - ((t - _covered - 0.05) / (1 - _covered - 0.05));
          return Opacity(
            opacity: fade.clamp(0.0, 1.0),
            child: CustomPaint(
              size: size,
              painter: _TidePainter(
                center: from,
                radius: cover * grow,
                color: widget.color,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TidePainter extends CustomPainter {
  _TidePainter({
    required this.center,
    required this.radius,
    required this.color,
  });

  final Offset center;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawCircle(center, radius, Paint()..color = color);

  @override
  bool shouldRepaint(_TidePainter old) =>
      old.radius != radius || old.color != color;
}
