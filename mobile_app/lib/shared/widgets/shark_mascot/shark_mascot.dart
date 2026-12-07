import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'svg_path.dart';

/// What the SharkHire shark is doing while the app waits. Each role dresses
/// the same friendly shark for the job at hand.
enum SharkRole {
  /// Just swimming: generic loading.
  swimming,

  /// Nightcap and Z bubbles: a slow first load while the server wakes up.
  sleeping,

  /// Reading glasses and a magnifying glass: reading details, searching.
  reader,

  /// Tie and briefcase: reading work experience.
  worker,

  /// Graduation cap and diploma: reading education.
  graduate,

  /// Happy, with skill tags bobbing around: finding skills.
  skills,

  /// Glasses and a clipboard of ticks: ranking matches.
  checker,

  /// Typing on a laptop: saving or building something.
  laptop,

  /// Postman cap and mail bag: sending or uploading.
  postman,

  /// Guard cap and a key: signing in, checking a link.
  guard,

  /// Eyes shut behind its fin: shown while a password is being typed.
  shy,
}

/// The friendly SharkHire shark (side view, facing right) acting out [role].
///
/// Drawn in code, so it stays sharp at any size and weighs nothing. Follows
/// the system "reduce motion" setting.
class SharkMascot extends StatefulWidget {
  const SharkMascot({
    super.key,
    this.role = SharkRole.swimming,
    this.width = 160,
    this.semanticsLabel,
    this.cycles,
  });

  final SharkRole role;

  /// How many times the motion plays before the shark rests; null loops for
  /// as long as it is shown (loaders). Empty and error states use a few
  /// cycles so the screen goes calm.
  final int? cycles;
  final double width;

  /// Read out by screen readers; null hides the shark from them (decor).
  final String? semanticsLabel;

  /// Height for a given [width] (the drawing is 240 × 150).
  static double heightFor(double width) => width * 150 / 240;

  @override
  State<SharkMascot> createState() => _SharkMascotState();
}

class _SharkMascotState extends State<SharkMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _c
        ..stop()
        ..value = 0.3;
    } else if (!_c.isAnimating && (widget.cycles == null || _c.value == 0)) {
      _c.repeat(count: widget.cycles);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paint = RepaintBoundary(
      child: CustomPaint(
        size: Size(widget.width, SharkMascot.heightFor(widget.width)),
        painter: _MascotPainter(role: widget.role, t: _c),
      ),
    );
    final label = widget.semanticsLabel;
    return label == null
        ? ExcludeSemantics(child: paint)
        : Semantics(image: true, label: label, child: paint);
  }
}

// Palette, matched to the logo: deep ocean back, white belly, cyan eye.
const _outline = Color(0xFF0B2A45);
const _fin = Color(0xFF1A507F);
const _backTop = Color(0xFF1A568C);
const _backBottom = Color(0xFF2F8BD0);
const _belly = Color(0xFFF4F8FB);
const _gill = Color(0xFF123E66);
const _cyan = Color(0xFF10AFEE);
const _sky = Color(0xFF7FD6F7);
const _blush = Color(0xFFFF8FA3);
const _gold = Color(0xFFF5C542);
const _leather = Color(0xFFB9784A);
const _leatherDark = Color(0xFF7A4E2E);
const _red = Color(0xFFE85D5D);
const _redDark = Color(0xFFC24848);
const _ink = Color(0xFF0E2134);
const _inkSoft = Color(0xFF132B42);
const _paper = Color(0xFFF3F6F9);
const _grey = Color(0xFF9FB0C0);
const _greyDark = Color(0xFF7A8B9C);
const _silver = Color(0xFFC6D3DF);
const _teal = Color(0xFF18ACC3);
const _ocean = Color(0xFF066CBE);
const _white = Color(0xFFFFFFFF);

final Map<String, Path> _paths = {};
Path _p(String d) => _paths.putIfAbsent(d, () => parseSvgPath(d));

const _bodyPath =
    'M24 78 C34 48 86 32 136 38 C166 42 190 58 193 74 C190 90 166 102 130 104 C90 108 44 100 24 78 Z';

class _MascotPainter extends CustomPainter {
  _MascotPainter({required this.role, required this.t}) : super(repaint: t);

  final SharkRole role;
  final Animation<double> t;

  late Canvas _canvas;

  // ---- small drawing helpers (all in the 240 × 150 drawing space) ----
  void _fill(String d, Color c, {double opacity = 1}) => _canvas.drawPath(
    _p(d),
    Paint()..color = c.withValues(alpha: c.a * opacity),
  );

  void _stroke(String d, Color c, double w, {double opacity = 1}) =>
      _canvas.drawPath(
        _p(d),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = c.withValues(alpha: c.a * opacity),
      );

  void _shape(String d, Color fill, {Color stroke = _outline, double w = 2}) {
    _fill(d, fill);
    _stroke(d, stroke, w);
  }

  void _circle(double x, double y, double r, Color c) =>
      _canvas.drawCircle(Offset(x, y), r, Paint()..color = c);

  void _ring(double x, double y, double r, Color c, double w) =>
      _canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..color = c,
      );

  void _rect(
    double x,
    double y,
    double w,
    double h,
    double r,
    Color fill, {
    Color? stroke,
    double sw = 2,
  }) {
    final rr = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, w, h),
      Radius.circular(r),
    );
    _canvas.drawRRect(rr, Paint()..color = fill);
    if (stroke != null) {
      _canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = sw
          ..color = stroke,
      );
    }
  }

  /// Runs [draw] rotated by [degrees] around ([x], [y]).
  void _rotated(double x, double y, double degrees, VoidCallback draw) {
    _canvas
      ..save()
      ..translate(x, y)
      ..rotate(degrees * math.pi / 180)
      ..translate(-x, -y);
    draw();
    _canvas.restore();
  }

  /// SVG-style "translate(tx ty) rotate(r) scale(s) translate(-cx -cy)".
  void _placed(
    double tx,
    double ty,
    double r,
    double s,
    double cx,
    double cy,
    VoidCallback draw,
  ) {
    _canvas
      ..save()
      ..translate(tx, ty)
      ..rotate(r * math.pi / 180)
      ..scale(s)
      ..translate(-cx, -cy);
    draw();
    _canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    _canvas = canvas;
    final v = t.value;
    final phase = v * 2 * math.pi;
    double wave(double times, [double offset = 0]) =>
        math.sin(phase * times + offset);

    canvas
      ..save()
      ..scale(size.width / 240);

    final sleeping = role == SharkRole.sleeping;
    if (sleeping) _pillow();

    canvas.save();
    if (sleeping) {
      // Slow breathing instead of swimming.
      final s = 1 + 0.03 * wave(2);
      canvas
        ..translate(110, 120)
        ..scale(s, 2 - s)
        ..translate(-110, -120);
    } else {
      canvas.translate(0, 4 * wave(2));
    }

    if (role == SharkRole.postman) {
      _stroke('M116 40 L150 100', _leatherDark, 4);
    }

    // Tail, wagging.
    _rotated(
      28,
      78,
      sleeping ? 2 * wave(2) : 8 * wave(6),
      () => _shape('M30 78 L4 50 C10 68 10 88 4 108 Z', _fin),
    );
    // Dorsal fin.
    _shape('M86 40 C92 22 100 12 114 7 C111 20 114 31 124 39 Z', _fin);
    // Body: blue back, white belly, outline on top.
    canvas.drawPath(
      _p(_bodyPath),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_backTop, _backBottom],
        ).createShader(const Rect.fromLTWH(0, 36, 200, 72)),
    );
    _fill(
      'M72 84 C104 82 152 78 192 74 C188 90 162 102 128 104 C100 106 82 100 72 84 Z',
      _belly,
    );
    _stroke(_bodyPath, _outline, 2);
    _stroke(
      'M124 58 q-4 9 0 18 M131 57 q-4 9 0 18 M138 58 q-3 8 0 15',
      _gill,
      2,
    );
    _stroke('M100 48 C120 42 150 44 170 52', _sky, 2.4, opacity: 0.45);

    _eye(v);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(166, 75), width: 11, height: 6.4),
      Paint()..color = _blush.withValues(alpha: 0.7),
    );
    _mouth();
    _head(wave);

    // Side fin, paddling (raised over the eyes when shy).
    if (role == SharkRole.shy) {
      _rotated(
        120,
        94,
        3 * wave(4),
        () => _shape(
          'M116 94 C122 74 140 58 166 54 C164 64 150 76 128 98 Z',
          _fin,
        ),
      );
    } else {
      _rotated(
        116,
        94,
        sleeping ? 0 : 7 * wave(4),
        () => _shape(
          'M112 92 C110 110 100 120 88 126 C106 124 124 112 132 98 Z',
          _fin,
        ),
      );
    }

    _front(v, wave);
    canvas.restore();

    if (sleeping) _zs(v);
    canvas.restore();
  }

  void _eye(double v) {
    switch (role) {
      case SharkRole.sleeping || SharkRole.shy:
        _stroke('M144 63 Q152 69 160 63', _outline, 3);
      case SharkRole.skills:
        _stroke('M144 65 Q152 56 160 65', _outline, 3);
      default:
        // A quick blink once per loop.
        final blink = v > 0.955 && v < 0.985 ? 0.12 : 1.0;
        _canvas
          ..save()
          ..translate(152, 62)
          ..scale(1, blink)
          ..translate(-152, -62);
        _circle(152, 62, 10, _white);
        _circle(154, 62, 6.5, _cyan);
        _circle(155, 62, 4, _outline);
        _circle(157, 59.5, 1.8, _white);
        _canvas.restore();
    }
  }

  void _mouth() {
    if (role == SharkRole.sleeping) {
      _canvas.drawOval(
        Rect.fromCenter(center: const Offset(176, 83), width: 8, height: 6.4),
        Paint()..color = _outline,
      );
      return;
    }
    _stroke('M162 81 Q172 89 183 79', _outline, 2.6);
    _fill('M168 84.5 l2 4 l2.2 -3.6 Z', _white);
    _stroke('M168 84.5 l2 4 l2.2 -3.6', _outline, 1);
  }

  void _glasses() {
    _ring(152, 62, 12.5, _gold, 2.4);
    _stroke('M139.5 60 L124 56', _gold, 2.4);
  }

  void _cap({required Color fill, required Color edge, bool star = false}) {
    _placed(160, 44, 0, 1.2, 163, 42, () {
      _fill('M142 46 C146 30 172 26 182 42 Z', fill);
      _stroke('M142 46 C146 30 172 26 182 42 Z', edge, 1.5);
      _fill('M176 41 L198 45 L180 47 Z', _outline);
      if (star) {
        _fill(
          'M160 32 l2 3.6 4 .6 -2.9 2.8 .7 4 -3.8 -2 -3.8 2 .7 -4 -2.9 -2.8 4 -.6 Z',
          _gold,
        );
      } else {
        _rect(155, 34, 9, 6, 1.5, _gold);
      }
    });
  }

  void _head(double Function(double, [double]) wave) {
    switch (role) {
      case SharkRole.sleeping:
        _shape('M142 46 Q150 18 124 16 Q168 10 182 44 Z', _cyan, w: 1.5);
        _canvas.drawOval(
          Rect.fromCenter(center: const Offset(162, 45), width: 44, height: 10),
          Paint()..color = _white,
        );
        _canvas.drawOval(
          Rect.fromCenter(center: const Offset(162, 45), width: 44, height: 10),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = _outline,
        );
        _circle(124, 16, 6, _white);
        _ring(124, 16, 6, _outline, 1.2);
      case SharkRole.reader || SharkRole.checker:
        _glasses();
      case SharkRole.graduate:
        _placed(146, 38, -12, 1.3, 163, 42, () {
          _shape(
            'M150 44 L150 52 C158 56 168 56 176 52 L176 44 Z',
            _ink,
            w: 1.5,
          );
          _shape(
            'M136 40 L163 30 L190 40 L163 50 Z',
            _inkSoft,
            stroke: _sky,
            w: 1.5,
          );
          _rotated(163, 40, 8 * wave(3), () {
            _stroke('M163 40 L186 43 L186 55', _gold, 2);
            _circle(186, 57, 3, _gold);
          });
        });
      case SharkRole.postman:
        _cap(fill: _ocean, edge: _outline);
      case SharkRole.guard:
        _cap(fill: _ink, edge: _sky, star: true);
      default:
        break;
    }
  }

  void _front(double v, double Function(double, [double]) wave) {
    final swing = 7 * wave(4);
    switch (role) {
      case SharkRole.reader:
        _rotated(180, 108, 11 * wave(3), () {
          _stroke('M190 96 L176 116', _leather, 6);
          _circle(200, 84, 16, _sky.withValues(alpha: 0.25));
          _ring(200, 84, 16, _gold, 4);
          _stroke('M192 78 q4 -5 10 -4', _white, 2, opacity: 0.8);
        });
      case SharkRole.worker:
        _fill('M160 89 L168 89 L166 94 L162 94 Z', _redDark);
        _fill('M162 94 L166 94 L170 110 L164 116 L158 110 Z', _red);
        _rotated(96, 118, swing, () {
          _stroke('M88 118 v-5 h16 v5', _leatherDark, 2.5);
          _rect(78, 118, 36, 24, 4, _leather, stroke: _leatherDark);
          _stroke('M78 127 h36', _leatherDark, 1.5);
        });
      case SharkRole.graduate:
        _rotated(96, 124, -18 + swing * 0.4, () {
          _rect(
            76,
            118,
            42,
            12,
            6,
            const Color(0xFFFFF6DC),
            stroke: const Color(0xFFC9A24A),
            sw: 1.5,
          );
          _rect(94, 118, 6, 12, 0, _red);
        });
      case SharkRole.skills:
        _tag(168, 14, 44, _teal, wave(5));
        _tag(196, 40, 36, _gold, wave(5, 1));
        _tag(118, 10, 46, const Color(0xFF7EE2B0), wave(5, 2));
      case SharkRole.checker:
        _rotated(200, 110, swing, () {
          _rect(186, 84, 34, 44, 4, _paper, stroke: _leather, sw: 3);
          _rect(196, 80, 14, 7, 2, _greyDark);
          _stroke('M192 98 l3 3 5 -6 M192 110 l3 3 5 -6', _teal, 2.2);
          _stroke('M204 99 h11 M204 111 h11 M192 121 h22', _grey, 2);
        });
      case SharkRole.laptop:
        _shape(
          'M150 70 L224 70 L224 120 L150 120 Z',
          _ink,
          stroke: _grey,
          w: 3,
        );
        // Code appears line by line, then starts again.
        double typed(double offset) =>
            ((((v * 4 + offset) % 1) * 8).floor() / 8).clamp(0.0, 1.0);
        _rect(158, 80, 40 * typed(0), 4, 2, _cyan);
        _rect(166, 90, 46 * typed(0.33), 4, 2, _sky);
        _rect(158, 100, 32 * typed(0.66), 4, 2, _teal);
        _circle(187, 113, 2, _sky);
        _shape(
          'M138 120 L236 120 L228 130 L146 130 Z',
          _silver,
          stroke: _greyDark,
        );
        _rotated(
          150,
          116,
          3 * wave(32),
          () => _shape(
            'M132 100 C140 112 150 118 162 120 C150 124 136 120 128 108 Z',
            _fin,
          ),
        );
      case SharkRole.postman:
        _rect(132, 96, 34, 26, 5, _leather, stroke: _leatherDark);
        _stroke('M132 104 h34', _leatherDark, 1.5);
        _rotated(148, 94, -10, () {
          _rect(138, 88, 20, 13, 2, _white, stroke: _ocean, sw: 1.5);
          _stroke('M139 89 l9 6 9 -6', _ocean, 1.2);
        });
      case SharkRole.guard:
        _rotated(96, 122, swing, () {
          _ring(90, 122, 8, _gold, 4);
          _stroke('M98 122 h22 m-6 0 v6 m-6 -6 v5', _gold, 4);
        });
      default:
        break;
    }
  }

  /// A small skill pill (two short lines stand in for the word).
  void _tag(double x, double y, double w, Color c, double bob) {
    final dy = 3 * bob;
    _rect(x, y + dy, w, 16, 8, c);
    _stroke('M${x + 8} ${y + 8 + dy} h${w * 0.45}', _ink, 2.4, opacity: 0.55);
    _circle(x + w - 9, y + 8 + dy, 2.4, _ink.withValues(alpha: 0.55));
  }

  void _pillow() {
    _canvas
      ..drawOval(
        Rect.fromCenter(center: const Offset(120, 130), width: 192, height: 30),
        Paint()..color = _silver,
      )
      ..drawOval(
        Rect.fromCenter(center: const Offset(120, 126), width: 180, height: 22),
        Paint()..color = _paper,
      );
  }

  /// Two Z bubbles drifting up from the sleeping shark.
  void _zs(double v) {
    for (final (offset, size) in [(0.0, 16.0), (0.5, 22.0)]) {
      final p = (v * 2 + offset) % 1;
      final opacity = p < 0.15 ? p / 0.15 : (1 - p).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: 'Z',
          style: TextStyle(
            fontSize: size * (0.7 + 0.4 * p),
            fontWeight: FontWeight.w800,
            color: _sky.withValues(alpha: opacity),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(_canvas, Offset(196 + 22 * p, 40 - 44 * p));
    }
  }

  @override
  bool shouldRepaint(_MascotPainter old) => old.role != role || old.t != t;
}
