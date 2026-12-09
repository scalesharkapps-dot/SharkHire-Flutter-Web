import 'package:material_ui/material_ui.dart';

/// A whole number that rolls up digit by digit from its previous value
/// (from 0 the first time), like a meter, settling with a small bounce.
/// Once still it is a plain [Text]. Shows the number at once when motion
/// is reduced.
class CountUpText extends StatelessWidget {
  const CountUpText(
    this.value, {
    super.key,
    this.style,
    this.duration = const Duration(milliseconds: 900),
  });

  final int value;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) =>
      RollingNumber(value: value, style: style, duration: duration);
}

class RollingNumber extends StatefulWidget {
  const RollingNumber({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 900),
  });

  final int value;
  final TextStyle? style;
  final Duration duration;

  @override
  State<RollingNumber> createState() => _RollingNumberState();
}

class _RollingNumberState extends State<RollingNumber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  int _from = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _play();
  }

  @override
  void didUpdateWidget(RollingNumber old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _from = old.value;
      _play();
    }
  }

  void _play() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still || _from == widget.value) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style
        .merge(widget.style)
        .merge(const TextStyle(fontFeatures: [FontFeature.tabularFigures()]));
    final label = '${widget.value}';
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        if (!_c.isAnimating || widget.value < 0 || _from < 0) {
          return Text(label, style: style);
        }
        final painter = TextPainter(
          text: TextSpan(text: '0', style: style),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final w = painter.width, h = painter.height;
        painter.dispose();
        final to = label;
        final n = to.length;
        final fromText = '$_from'.padLeft(n, '0');
        final from = fromText.substring(fromText.length - n);
        const step = 0.08;
        final span = 1 - step * (n - 1);
        return Semantics(
          label: label,
          excludeSemantics: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < n; i++)
                _column(
                  int.parse(from[i]),
                  int.parse(to[i]),
                  Curves.easeOutBack.transform(
                    ((_c.value - i * step) / span).clamp(0.0, 1.0),
                  ),
                  w,
                  h,
                  style,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _column(int a, int b, double p, double w, double h, TextStyle s) {
    final pos = a + (b - a) * p;
    return SizedBox(
      width: w,
      height: h,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: h * 10,
          maxHeight: h * 10,
          child: Transform.translate(
            offset: Offset(0, -pos * h),
            child: Column(
              children: [
                for (var d = 0; d < 10; d++)
                  SizedBox(
                    height: h,
                    child: Text('$d', style: s),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
