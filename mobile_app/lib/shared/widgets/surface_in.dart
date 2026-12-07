import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Rises [child] up from below with a small bounce, like something
/// surfacing, after [delay]. Shown at once when motion is reduced.
class SurfaceIn extends StatefulWidget {
  const SurfaceIn({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<SurfaceIn> createState() => _SurfaceInState();
}

class _SurfaceInState extends State<SurfaceIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  Timer? _timer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
    } else if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      final rise = Curves.easeOutBack.transform(_c.value);
      final fade = Curves.easeOut.transform((_c.value / 0.5).clamp(0.0, 1.0));
      return Opacity(
        opacity: fade,
        child: Transform.translate(
          offset: Offset(0, 44 * (1 - rise)),
          child: child,
        ),
      );
    },
    child: widget.child,
  );
}
