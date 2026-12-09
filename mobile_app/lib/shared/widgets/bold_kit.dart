import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_typography.dart';

/// "Bold" look used by the welcome screens and the roles picker: near-black
/// ground, huge uppercase type, one teal accent, pill buttons. These screens
/// stay dark in both app themes, like a splash.
abstract final class Bold {
  static const Color ground = Color(0xFF05090E);
  static const Color raised = Color(0xFF0E1620);
  static const Color raisedLine = Color(0xFF1A2633);
  static const Color chip = Color(0xFF16202B);
  static const Color ink = Color(0xFFE9F0F6);
  static const Color muted = Color(0xFF93A6B8);
  static const Color faint = Color(0xFF7E91A4);
  static const Color accent = Color(0xFF18ACC3);
  static const Color onLight = Color(0xFF05090E);
}

/// Huge uppercase statement; [spans] marked `true` are drawn in the accent.
/// Each line rises once from behind an invisible edge, one after another.
class BoldHeadline extends StatefulWidget {
  const BoldHeadline({
    super.key,
    required this.spans,
    required this.semanticsLabel,
    this.fontSize = 60,
  });

  final List<(String, bool)> spans;
  final String semanticsLabel;
  final double fontSize;

  @override
  State<BoldHeadline> createState() => _BoldHeadlineState();
}

class _BoldHeadlineState extends State<BoldHeadline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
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

  /// The spans split into lines at each line break, keeping their accent.
  List<List<(String, bool)>> get _lines {
    final lines = <List<(String, bool)>>[[]];
    for (final (t, accent) in widget.spans) {
      final parts = t.split('\n');
      for (var i = 0; i < parts.length; i++) {
        if (i > 0) lines.add([]);
        if (parts[i].isNotEmpty) lines.last.add((parts[i], accent));
      }
    }
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: AppFonts.display,
      fontSize: widget.fontSize,
      height: 0.92,
      letterSpacing: -1.2,
    );
    final lines = _lines;
    return Semantics(
      header: true,
      label: widget.semanticsLabel,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < lines.length; i++)
                _line(i, lines.length, lines[i], style),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(int i, int n, List<(String, bool)> parts, TextStyle style) {
    final text = Text.rich(
      TextSpan(
        children: [
          for (final (t, accent) in parts)
            TextSpan(
              text: t.toUpperCase(),
              style: TextStyle(color: accent ? Bold.accent : Bold.ink),
            ),
        ],
      ),
      style: style,
    );
    final start = i * 0.12;
    final t = Curves.easeOutCubic.transform(
      ((_c.value - start) / (1 - 0.12 * (n - 1))).clamp(0.0, 1.0),
    );
    if (t == 1) return text;
    return ClipRect(
      child: FractionalTranslation(
        translation: Offset(0, 1.1 * (1 - t)),
        child: text,
      ),
    );
  }
}

/// Brand row at the top of the bold screens: two accent bars + wordmark,
/// or a small label on the left.
class BoldTopBar extends StatelessWidget {
  const BoldTopBar({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (label == null)
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_Bar(width: 40), SizedBox(height: 6), _Bar(width: 26)],
          )
        else
          Expanded(
            child: Text(
              label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppFonts.label,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                letterSpacing: 0.2,
                color: Bold.muted,
              ),
            ),
          ),
        const SizedBox(width: 12),
        if (label == null) const Spacer(),
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'Shark'),
              TextSpan(
                text: 'Hire',
                style: TextStyle(color: Bold.accent),
              ),
            ],
          ),
          style: TextStyle(
            fontFamily: AppFonts.display,
            fontSize: 16,
            color: Bold.ink,
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 5,
    decoration: const BoxDecoration(
      color: Bold.accent,
      borderRadius: BorderRadius.all(Radius.circular(3)),
    ),
  );
}

ButtonStyle _boldStyle(Color bg, Color fg) => FilledButton.styleFrom(
  backgroundColor: bg,
  foregroundColor: fg,
  minimumSize: const Size(64, 58),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(18)),
  ),
  textStyle: const TextStyle(
    fontFamily: AppFonts.label,
    fontWeight: FontWeight.w800,
    fontSize: 16,
  ),
);

/// Light (or accent) pill button on the dark ground.
class BoldPrimaryButton extends StatelessWidget {
  const BoldPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailingArrow = false,
    this.accent = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool trailingArrow;

  /// Fills the button with the accent instead of the light ink.
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final style = _boldStyle(accent ? Bold.accent : Bold.ink, Bold.onLight);
    if (!trailingArrow) {
      return FilledButton(
        onPressed: onPressed,
        style: style,
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
    }
    return FilledButton(
      onPressed: onPressed,
      style: style.copyWith(
        padding: const WidgetStatePropertyAll(EdgeInsets.fromLTRB(22, 8, 8, 8)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Bold.onLight,
              borderRadius: BorderRadius.all(Radius.circular(14)),
            ),
            child: const Icon(
              Icons.arrow_forward_rounded,
              color: Bold.accent,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dark raised pill button.
class BoldSecondaryButton extends StatelessWidget {
  const BoldSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: _boldStyle(Bold.chip, Bold.ink),
    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}

/// Small rounded chip on the dark ground.
class BoldChip extends StatelessWidget {
  const BoldChip(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: const BoxDecoration(
      color: Bold.chip,
      borderRadius: BorderRadius.all(Radius.circular(15)),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontFamily: AppFonts.label,
        fontWeight: FontWeight.w600,
        fontSize: 13,
        color: Bold.ink,
      ),
    ),
  );
}
