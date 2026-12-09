import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Search hint that rolls through real examples every few seconds, so
/// people see what they can search. Shows the first one when motion is
/// reduced.
class RollingHint extends StatefulWidget {
  const RollingHint({super.key, required this.hints, this.style});

  final List<String> hints;
  final TextStyle? style;

  static const every = Duration(milliseconds: 2800);

  /// Examples used by the job search bars.
  static const jobExamples = [
    'Search "Flutter developer"',
    'Search "Remote designer"',
    'Search "Jobs in Dubai"',
    'Search "Data analyst"',
  ];

  @override
  State<RollingHint> createState() => _RollingHintState();
}

class _RollingHintState extends State<RollingHint> {
  Timer? _timer;
  int _i = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _timer?.cancel();
    if (!still && widget.hints.length > 1) {
      _timer = Timer.periodic(RollingHint.every, (_) {
        if (mounted) setState(() => _i = (_i + 1) % widget.hints.length);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.centerLeft,
          children: [...previous, ?current],
        ),
        transitionBuilder: (child, a) {
          final incoming = child.key == ValueKey(_i);
          return FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                begin: Offset(0, incoming ? 0.9 : -0.9),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
          );
        },
        child: Text(
          widget.hints[_i],
          key: ValueKey(_i),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: widget.style,
        ),
      ),
    );
  }
}
