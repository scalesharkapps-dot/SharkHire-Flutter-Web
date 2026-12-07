import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'shark_fin.dart';

/// When the field inside gets focus, a small fin swims once along its top
/// edge, left to right, then dips away. Nothing moves with reduced motion.
class FocusFin extends StatefulWidget {
  const FocusFin({super.key, required this.child});

  final Widget child;

  static const double finWidth = 18;

  @override
  State<FocusFin> createState() => _FocusFinState();
}

class _FocusFinState extends State<FocusFin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  void _onFocus(bool focused) {
    if (!focused) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const w = FocusFin.finWidth;
    const h = w * 16 / 24;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: _onFocus,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          widget.child,
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final v = _c.value;
              if (v == 0 || v == 1) return const SizedBox.shrink();
              final x = Curves.easeInOutCubic.transform(
                (v / 0.8).clamp(0.0, 1.0),
              );
              // Fades and sinks over the last fifth of the swim.
              final out = ((v - 0.8) / 0.2).clamp(0.0, 1.0);
              return Positioned(
                left: 12,
                right: 12,
                top: -h + 1 + out * h,
                height: h,
                child: IgnorePointer(
                  child: Align(
                    alignment: Alignment(-1 + 2 * x, 0),
                    child: Opacity(
                      opacity: 1 - out,
                      child: const SharkFin(width: w, color: AppColors.teal),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
