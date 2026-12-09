import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'shark_fin.dart';

/// Profile completion as a round tank of water filled to [value] (0..1),
/// with the fin circling the rim. The water rises from its last level.
class ProfileTank extends StatefulWidget {
  const ProfileTank({
    super.key,
    required this.value,
    this.size = 64,
    this.onDark = false,
  });

  final double value;
  final double size;

  /// Drawn on a navy band (light text, translucent glass).
  final bool onDark;

  @override
  State<ProfileTank> createState() => _ProfileTankState();
}

class _ProfileTankState extends State<ProfileTank>
    with TickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  double _from = 0;
  Timer? _rest;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _wave.stop();
      _fill.value = 1;
    } else {
      // Waves move for a few seconds, then the water rests.
      if (_rest == null) {
        _wave.repeat();
        _rest = Timer(const Duration(seconds: 6), _wave.stop);
      }
      if (_fill.value == 0) _fill.forward();
    }
  }

  @override
  void didUpdateWidget(ProfileTank old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _from = old.value;
      _fill.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _rest?.cancel();
    _wave.dispose();
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final percent = (widget.value.clamp(0.0, 1.0) * 100).round();
    final ink = widget.onDark ? AppColors.white : AppColors.textPrimary;
    return Semantics(
      label: 'Profile $percent percent complete',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_wave, _fill]),
          builder: (context, _) {
            final level =
                _from +
                (widget.value - _from) *
                    Curves.easeOutCubic.transform(_fill.value);
            final angle = -math.pi / 2 + 2 * math.pi * level;
            final r = widget.size / 2;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TankPainter(
                      level: level.clamp(0.0, 1.0),
                      phase: _wave.value * 2 * math.pi,
                      glass: widget.onDark
                          ? AppColors.white.withValues(alpha: 0.12)
                          : AppColors.surfaceMuted,
                      rim: widget.onDark
                          ? AppColors.white.withValues(alpha: 0.25)
                          : AppColors.borderStrong,
                    ),
                  ),
                ),
                Center(
                  child: Text(
                    '$percent%',
                    style: TextStyle(
                      fontSize: widget.size * 0.24,
                      fontWeight: FontWeight.w600,
                      color: ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                // The fin rides the rim at the water's level.
                Positioned(
                  left: r + r * math.cos(angle) - 7,
                  top: r + r * math.sin(angle) - 10,
                  child: Transform.rotate(
                    angle: angle + math.pi / 2,
                    child: const SharkFin(width: 14),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TankPainter extends CustomPainter {
  _TankPainter({
    required this.level,
    required this.phase,
    required this.glass,
    required this.rim,
  });

  final double level;
  final double phase;
  final Color glass;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final circle = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    canvas.drawPath(circle, Paint()..color = glass);
    canvas.save();
    canvas.clipPath(circle);
    final y = size.height * (1 - level);
    final amp = level <= 0 || level >= 1 ? 0.0 : size.height * 0.035;
    for (final (shift, color) in [
      (math.pi, AppColors.teal.withValues(alpha: 0.45)),
      (0.0, AppColors.teal.withValues(alpha: 0.85)),
    ]) {
      final water = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 2) {
        water.lineTo(
          x,
          y + amp * math.sin(x / size.width * 2 * math.pi + phase + shift),
        );
      }
      water
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(water, Paint()..color = color);
    }
    canvas.restore();
    canvas.drawCircle(
      c,
      r - 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = rim,
    );
  }

  @override
  bool shouldRepaint(_TankPainter old) =>
      old.level != level || old.phase != phase;
}
