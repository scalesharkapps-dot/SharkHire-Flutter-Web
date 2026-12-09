import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'shark_fin.dart';

/// On/off switch whose track fills with water from left to right when
/// turned on, with a tiny fin on the knob. Turning it off drains it.
class WaterSwitch extends StatelessWidget {
  const WaterSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  static const _w = 52.0, _h = 32.0, _knob = 24.0;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final enabled = onChanged != null;
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: value ? 1 : 0),
            duration: still ? Duration.zero : const Duration(milliseconds: 380),
            curve: Curves.easeInOutCubic,
            builder: (context, t, _) => Opacity(
              opacity: enabled ? 1 : 0.5,
              child: SizedBox(
                width: _w,
                height: _h,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _TrackPainter(
                          fill: t,
                          empty: AppColors.surfaceMuted,
                          rim: AppColors.borderStrong,
                          water: AppColors.ocean,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 4 + (_w - _knob - 8) * t,
                      top: (_h - _knob) / 2,
                      child: Container(
                        width: _knob,
                        height: _knob,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x29000000),
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Opacity(
                          opacity: t,
                          child: const SharkFin(width: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.fill,
    required this.empty,
    required this.rim,
    required this.water,
  });

  final double fill;
  final Color empty;
  final Color rim;
  final Color water;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    canvas.drawRRect(rr, Paint()..color = empty);
    if (fill > 0) {
      canvas.save();
      canvas.clipRRect(rr);
      // The water's front edge is a small wave while it moves.
      final front = size.width * fill;
      final wobble = fill < 1 ? 3.0 : 0.0;
      final p = Path()..moveTo(0, 0);
      p.lineTo(front, 0);
      for (var y = 0.0; y <= size.height; y += 2) {
        p.lineTo(front + wobble * math.sin(y / size.height * 2 * math.pi), y);
      }
      p
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(p, Paint()..color = water);
      canvas.restore();
    }
    if (fill < 1) {
      canvas.drawRRect(
        rr.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = rim.withValues(alpha: 1 - fill),
      );
    }
  }

  @override
  bool shouldRepaint(_TrackPainter old) => old.fill != fill;
}
