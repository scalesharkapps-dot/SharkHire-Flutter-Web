import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// SharkHire's signature mark: a small teal fin. Used only where something
/// moves for the user (the open tab, a saved job flying to Saved, refresh).
class SharkFin extends StatelessWidget {
  const SharkFin({super.key, this.width = 20, this.color});

  final double width;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * 16 / 24),
    painter: _FinPainter(color ?? AppColors.teal),
  );
}

class _FinPainter extends CustomPainter {
  const _FinPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24, sy = size.height / 16;
    final path = Path()
      ..moveTo(2 * sx, 15 * sy)
      ..cubicTo(6 * sx, 9 * sy, 10 * sx, 3 * sy, 18 * sx, 1 * sy)
      ..cubicTo(16 * sx, 6 * sy, 17 * sx, 11 * sy, 22 * sx, 15 * sy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FinPainter old) => old.color != color;
}

/// Where a flying fin lands: the bottom navigation bar registers itself
/// here, with its tab count.
abstract final class FinTarget {
  static final barKey = GlobalKey(debugLabel: 'bottom-bar');
  static int tabCount = 4;
}

/// Sends a fin from [from] (e.g. a job card that was just saved) down to
/// tab [tabIndex] of the bottom bar. Does nothing on wide screens (no
/// bottom bar) or when motion is reduced.
void flyFinToTab(BuildContext from, {int tabIndex = 2}) {
  if (MediaQuery.maybeDisableAnimationsOf(from) ?? false) return;
  final overlay = Overlay.maybeOf(from, rootOverlay: true);
  final origin = from.findRenderObject();
  final bar = FinTarget.barKey.currentContext?.findRenderObject();
  if (overlay == null ||
      origin is! RenderBox ||
      bar is! RenderBox ||
      !origin.attached ||
      !bar.attached) {
    return;
  }
  final box = overlay.context.findRenderObject();
  if (box is! RenderBox) return;
  // The card's bottom-right corner, where its bookmark sits.
  final start = box.globalToLocal(
    origin.localToGlobal(origin.size.bottomRight(const Offset(-28, -24))),
  );
  final slot = bar.size.width / FinTarget.tabCount;
  final end = box.globalToLocal(
    bar.localToGlobal(Offset(slot * (tabIndex + 0.5), 10)),
  );
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) =>
        _FinFlight(start: start, end: end, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _FinFlight extends StatefulWidget {
  const _FinFlight({
    required this.start,
    required this.end,
    required this.onDone,
  });

  final Offset start;
  final Offset end;
  final VoidCallback onDone;

  @override
  State<_FinFlight> createState() => _FinFlightState();
}

class _FinFlightState extends State<_FinFlight>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(_c.value);
        // A gentle arc: up a little, then down into the tab.
        final p = Offset.lerp(widget.start, widget.end, t)!;
        final lift = -40 * (1 - (2 * t - 1) * (2 * t - 1));
        final fade = _c.value < 0.1
            ? _c.value * 10
            : _c.value > 0.85
            ? (1 - _c.value) / 0.15
            : 1.0;
        return Stack(
          children: [
            Positioned(
              left: p.dx - 11,
              top: p.dy + lift - 8,
              child: Opacity(
                opacity: fade.clamp(0, 1),
                child: Transform.scale(
                  scale: 1 - 0.3 * t,
                  child: const SharkFin(width: 22),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
