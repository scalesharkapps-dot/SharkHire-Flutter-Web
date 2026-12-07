import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'shark_fin.dart';

/// Pull to refresh with SharkHire's own indicator: a strip of water slides
/// in at the top and a fin cuts across it until the refresh is done.
class SharkRefresh extends StatefulWidget {
  const SharkRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.edgeOffset = 0,
  });

  final RefreshCallback onRefresh;
  final Widget child;

  /// Space above the strip (e.g. the status bar over a full-bleed header).
  final double edgeOffset;

  @override
  State<SharkRefresh> createState() => _SharkRefreshState();
}

class _SharkRefreshState extends State<SharkRefresh> {
  RefreshIndicatorStatus? _status;

  bool get _showing => switch (_status) {
    RefreshIndicatorStatus.armed ||
    RefreshIndicatorStatus.snap ||
    RefreshIndicatorStatus.refresh => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      RefreshIndicator.noSpinner(
        onRefresh: widget.onRefresh,
        semanticsLabel: 'Refreshing jobs',
        onStatusChange: (s) {
          if (mounted && s != _status) setState(() => _status = s);
        },
        child: widget.child,
      ),
      Positioned(
        top: widget.edgeOffset,
        left: 0,
        right: 0,
        child: IgnorePointer(
          child: AnimatedSlide(
            offset: _showing ? Offset.zero : const Offset(0, -1),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: _showing ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              child: _WaterStrip(moving: _showing),
            ),
          ),
        ),
      ),
    ],
  );
}

class _WaterStrip extends StatefulWidget {
  const _WaterStrip({required this.moving});

  final bool moving;

  @override
  State<_WaterStrip> createState() => _WaterStripState();
}

class _WaterStripState extends State<_WaterStrip>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didUpdateWidget(_WaterStrip old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  void _sync() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.moving && !still) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) => Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _WavePainter(
                  phase: _c.value,
                  color: AppColors.oceanTintStrong,
                ),
              ),
            ),
            Positioned(
              left: -24 + (box.maxWidth + 48) * _c.value,
              bottom: 14,
              child: const SharkFin(width: 24),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WavePainter extends CustomPainter {
  const _WavePainter({required this.phase, required this.color});

  final double phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final top = size.height - 18;
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += 4) {
      final y = top + 4 * math.sin((x / 50 + phase * 2) * math.pi);
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.phase != phase || old.color != color;
}
