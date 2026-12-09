import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/shark_fin.dart';

/// New matching jobs since the last visit: a small school of fish (one per
/// job, up to 5) swims once across the top of Home, then "N new today"
/// pops in for a few seconds. Nothing shows when [count] is 0.
class FishSchool extends StatefulWidget {
  const FishSchool({super.key, required this.count});

  final int count;

  @override
  State<FishSchool> createState() => _FishSchoolState();
}

class _FishSchoolState extends State<FishSchool>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  bool _pill = false;
  Timer? _hide;

  @override
  void didUpdateWidget(FishSchool old) {
    super.didUpdateWidget(old);
    if (widget.count > 0 && old.count == 0) _play();
  }

  @override
  void initState() {
    super.initState();
    if (widget.count > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _play();
      });
    }
  }

  Future<void> _play() async {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!still) await _swim.forward(from: 0);
    if (!mounted) return;
    setState(() => _pill = true);
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _pill = false);
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    _swim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.count.clamp(0, 5);
    final text = Theme.of(context).textTheme;
    return IgnorePointer(
      child: SizedBox(
        height: 40,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (_swim.isAnimating || _swim.value > 0 && _swim.value < 1)
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, box) => AnimatedBuilder(
                    animation: _swim,
                    builder: (context, _) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (var i = 0; i < n; i++) _fish(i, box.maxWidth),
                      ],
                    ),
                  ),
                ),
              ),
            AnimatedScale(
              scale: _pill ? 1 : 0.6,
              duration: const Duration(milliseconds: 320),
              curve: _pill ? Curves.easeOutBack : Curves.easeIn,
              child: AnimatedOpacity(
                opacity: _pill ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: Semantics(
                  liveRegion: _pill,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                    decoration: ShapeDecoration(
                      color: AppColors.teal,
                      shape: const StadiumBorder(),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SharkFin(width: 14, color: Color(0xFF062030)),
                        const SizedBox(width: 6),
                        Text(
                          widget.count == 1
                              ? '1 new match today'
                              : '${widget.count} new matches today',
                          style: text.labelMedium?.copyWith(
                            color: const Color(0xFF062030),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A fish from the left edge to past the right, each a little behind
  /// and above or below the one in front.
  Widget _fish(int i, double width) {
    final lag = i * 0.08;
    final t = ((_swim.value - lag) / (1 - 0.4)).clamp(0.0, 1.0);
    final x = -30 + (width + 60) * Curves.easeInOutSine.transform(t);
    final y =
        12 +
        (i.isEven ? -1 : 1) * (i + 1) * 3.0 +
        math.sin(t * math.pi * 4 + i) * 3;
    return Positioned(
      left: x - i * 14,
      top: y,
      child: Opacity(
        opacity: t <= 0 || t >= 1 ? 0 : 0.9,
        child: CustomPaint(size: const Size(16, 9), painter: _FishPainter()),
      ),
    );
  }
}

class _FishPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.teal;
    final h = size.height;
    canvas.drawOval(Rect.fromLTWH(4, 0, size.width - 4, h), paint);
    canvas.drawPath(
      Path()
        ..moveTo(5, h / 2)
        ..lineTo(0, 0)
        ..lineTo(0, h)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_FishPainter old) => false;
}
