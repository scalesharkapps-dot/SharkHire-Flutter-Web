import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// [showModalBottomSheet] whose sheet arrives on a wave: a soft teal wave
/// runs along its top edge and settles flat, like water reaching the shore.
Future<T?> showSeaSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useRootNavigator = false,
  bool useSafeArea = false,
  bool? showDragHandle,
  Color? backgroundColor,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: isScrollControlled,
  useRootNavigator: useRootNavigator,
  useSafeArea: useSafeArea,
  showDragHandle: showDragHandle,
  backgroundColor: backgroundColor,
  builder: (context) => WaveEdge(child: builder(context)),
);

/// Draws a wave along the top edge of [child] that flattens and fades.
class WaveEdge extends StatefulWidget {
  const WaveEdge({super.key, required this.child});

  final Widget child;

  @override
  State<WaveEdge> createState() => _WaveEdgeState();
}

class _WaveEdgeState extends State<WaveEdge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
    } else {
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
    children: [
      widget.child,
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: 14,
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => _c.value >= 1
                ? const SizedBox.shrink()
                : CustomPaint(painter: _WavePainter(_c.value)),
          ),
        ),
      ),
    ],
  );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final settle = Curves.easeOutCubic.transform(t);
    final amp = 5 * (1 - settle);
    final p = Path();
    for (var x = 0.0; x <= size.width; x += 3) {
      final y =
          3 +
          amp * math.sin(x / size.width * 2 * math.pi * 2.5 - t * 2 * math.pi);
      x == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = AppColors.teal.withValues(alpha: 0.7 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.t != t;
}
