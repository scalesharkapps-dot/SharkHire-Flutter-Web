import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'shark_fin.dart';

/// Setup steps drawn as a gentle wave with a dot per step. The fin rides
/// over the wave from the step before to [current] (0-based) once.
class WaveSteps extends StatefulWidget {
  const WaveSteps({super.key, required this.labels, required this.current});

  final List<String> labels;
  final int current;

  @override
  State<WaveSteps> createState() => _WaveStepsState();
}

class _WaveStepsState extends State<WaveSteps>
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
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still || widget.current == 0) {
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

  static const _amp = 5.0, _top = 14.0;

  double _waveY(double x, double width) =>
      _top + _amp * math.sin(x / width * 2 * math.pi * 1.5);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final n = widget.labels.length;
    return Semantics(
      label: 'Step ${widget.current + 1}: ${widget.labels[widget.current]}',
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          double dotX(int i) => 8 + (w - 16) * i / (n - 1);
          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final from = math.max(0, widget.current - 1);
              final t = Curves.easeInOutCubic.transform(_c.value);
              final x = dotX(from) + (dotX(widget.current) - dotX(from)) * t;
              final y = _waveY(x, w);
              // Tilt the fin along the wave's slope.
              final slope =
                  _amp *
                  2 *
                  math.pi *
                  1.5 /
                  w *
                  math.cos(x / w * 2 * math.pi * 1.5);
              return SizedBox(
                height: 52,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _WavePainter(
                          waveY: (x) => _waveY(x, w),
                          doneTo: x,
                          dots: [for (var i = 0; i < n; i++) dotX(i)],
                          reached: widget.current,
                        ),
                      ),
                    ),
                    Positioned(
                      left: x - 9,
                      top: y - 15,
                      child: Transform.rotate(
                        angle: math.atan(slope),
                        child: const SharkFin(width: 18),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 30,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [for (var i = 0; i < n; i++) _label(i, text)],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _label(int i, TextTheme text) => Text(
    widget.labels[i],
    style: text.labelSmall?.copyWith(
      color: i <= widget.current
          ? AppColors.textPrimary
          : AppColors.textTertiary,
    ),
  );
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.waveY,
    required this.doneTo,
    required this.dots,
    required this.reached,
  });

  final double Function(double x) waveY;
  final double doneTo;
  final List<double> dots;
  final int reached;

  @override
  void paint(Canvas canvas, Size size) {
    Path line(double from, double to) {
      final p = Path()..moveTo(from, waveY(from));
      for (var x = from; x <= to; x += 2) {
        p.lineTo(x, waveY(x));
      }
      return p;
    }

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      line(dots.first, dots.last),
      stroke..color = AppColors.border,
    );
    canvas.drawPath(line(dots.first, doneTo), stroke..color = AppColors.teal);
    for (final (i, x) in dots.indexed) {
      canvas.drawCircle(
        Offset(x, waveY(x)),
        4,
        Paint()..color = i <= reached ? AppColors.teal : AppColors.border,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.doneTo != doneTo;
}
