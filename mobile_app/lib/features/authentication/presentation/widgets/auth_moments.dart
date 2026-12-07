import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/shark_loader.dart';

/// The shark above the sign-in forms. It covers its eyes with its fin while
/// the password field has focus: "we don't look".
class ShyShark extends StatefulWidget {
  const ShyShark({super.key, required this.passwordFocus, this.width = 112});

  final FocusNode passwordFocus;
  final double width;

  @override
  State<ShyShark> createState() => _ShySharkState();
}

class _ShySharkState extends State<ShyShark> {
  @override
  void initState() {
    super.initState();
    widget.passwordFocus.addListener(_changed);
  }

  @override
  void didUpdateWidget(ShyShark old) {
    super.didUpdateWidget(old);
    if (old.passwordFocus != widget.passwordFocus) {
      old.passwordFocus.removeListener(_changed);
      widget.passwordFocus.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.passwordFocus.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final shy = widget.passwordFocus.hasFocus;
    return SizedBox(
      width: widget.width,
      height: SharkMascot.heightFor(widget.width),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(
            scale: Tween(begin: 0.94, end: 1.0).animate(a),
            child: child,
          ),
        ),
        child: SharkMascot(
          key: ValueKey(shy),
          role: shy ? SharkRole.shy : SharkRole.swimming,
          width: widget.width,
          cycles: 2,
        ),
      ),
    );
  }
}

/// Shakes [child] once, small and quick, each time [trigger] changes
/// (e.g. after a wrong password). Still when motion is reduced.
class ShakeOnChange extends StatefulWidget {
  const ShakeOnChange({super.key, required this.trigger, required this.child});

  final Object? trigger;
  final Widget child;

  @override
  State<ShakeOnChange> createState() => _ShakeOnChangeState();
}

class _ShakeOnChangeState extends State<ShakeOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void didUpdateWidget(ShakeOnChange old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      final t = _c.value;
      final dx = t == 0 || t == 1
          ? 0.0
          : math.sin(t * 3 * 2 * math.pi) * 6 * (1 - t);
      return Transform.translate(offset: Offset(dx, 0), child: child);
    },
    child: widget.child,
  );
}
