import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/fade_in_up.dart';
import '../../../../shared/widgets/shark_loader.dart';
import '../../data/models/resume_models.dart';

/// One thing found in the CV, shown in "Found so far".
@immutable
class CvFoundItem {
  const CvFoundItem(this.tag, this.label, this.value, {this.chips = const []});

  /// Two letters in the small tile (ID, EX, ED, SK…).
  final String tag;
  final String label;
  final String value;

  /// Skills are shown as chips instead of [value].
  final List<String> chips;
}

/// The real details read from the CV, in reading order.
List<CvFoundItem> cvFoundItems(ParsedProfile p) {
  String join(List<String?> parts) =>
      parts.where((s) => s != null && s.trim().isNotEmpty).join(' · ');
  return [
    if (p.fullName.trim().isNotEmpty) CvFoundItem('ID', 'Name', p.fullName),
    if (p.location != null && p.location!.trim().isNotEmpty)
      CvFoundItem('CI', 'City', p.location!),
    for (final e in p.experience.take(3))
      CvFoundItem(
        'EX',
        'Experience',
        join([e.jobTitle, e.organization, e.period]),
      ),
    for (final e in p.education.take(2))
      CvFoundItem(
        'ED',
        'Education',
        join([e.qualification, e.institution, e.period]),
      ),
    if (p.skills.isNotEmpty)
      CvFoundItem(
        'SK',
        'Skills',
        '',
        chips: [
          ...p.skills.take(10),
          if (p.skills.length > 10) '+${p.skills.length - 10}',
        ],
      ),
  ];
}

/// The CV processing screen: the shark dressed for the section being read,
/// a small CV page whose current section glows, a "now reading" line, what
/// was found, and overall progress.
///
/// The server reports the big steps ([stage]). During "read", the app walks
/// the fin through the sections itself; the real details ([found]) arrive
/// together when reading is done and pop in one by one.
class CvReadingView extends StatefulWidget {
  const CvReadingView({super.key, required this.stage, this.found = const []});

  final CvProcessingStage stage;
  final List<CvFoundItem> found;

  @override
  State<CvReadingView> createState() => _CvReadingViewState();
}

const _sections = ['Details', 'Experience', 'Education', 'Skills'];
const _reading = [
  ('Reading your details', 'Name, city and contact'),
  ('Reading your experience', 'Jobs, companies and years'),
  ('Reading your education', 'Degrees, schools and years'),
  ('Finding your skills', 'Tools, languages and frameworks'),
];

class _CvReadingViewState extends State<CvReadingView> {
  int _section = 0;
  Timer? _walk;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(CvReadingView old) {
    super.didUpdateWidget(old);
    if (old.stage != widget.stage) _sync();
  }

  void _sync() {
    if (widget.stage == CvProcessingStage.extracting) {
      _walk ??= Timer.periodic(const Duration(milliseconds: 1200), (_) {
        if (_section < _sections.length - 1) {
          setState(() => _section++);
        }
      });
    } else {
      _walk?.cancel();
      _walk = null;
    }
  }

  @override
  void dispose() {
    _walk?.cancel();
    super.dispose();
  }

  /// Index of the glowing section, or null when none is being read.
  int? get _active =>
      widget.stage == CvProcessingStage.extracting ? _section : null;

  bool _isDone(int i) => switch (widget.stage) {
    CvProcessingStage.uploading => false,
    CvProcessingStage.extracting => i < _section,
    _ => true,
  };

  (String, String) get _now => switch (widget.stage) {
    CvProcessingStage.uploading => ('Uploading your CV', 'Checking the file'),
    CvProcessingStage.extracting => _reading[_section],
    CvProcessingStage.building => (
      'Building your profile',
      'Putting everything together',
    ),
    CvProcessingStage.matching => (
      'Finding matching jobs',
      'Ranking jobs worldwide by fit',
    ),
    CvProcessingStage.done => ('Your CV is ready', 'Here is what we found'),
  };

  /// The shark dresses for what is being read right now.
  SharkRole get _role => switch (widget.stage) {
    CvProcessingStage.uploading => SharkRole.postman,
    CvProcessingStage.extracting => const [
      SharkRole.reader,
      SharkRole.worker,
      SharkRole.graduate,
      SharkRole.skills,
    ][_section],
    CvProcessingStage.building => SharkRole.laptop,
    CvProcessingStage.matching => SharkRole.checker,
    CvProcessingStage.done => SharkRole.swimming,
  };

  double get _progress => switch (widget.stage) {
    CvProcessingStage.uploading => 0.12,
    CvProcessingStage.extracting => 0.26 + _section * 0.16,
    CvProcessingStage.building => 0.88,
    CvProcessingStage.matching => 0.96,
    CvProcessingStage.done => 1,
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (title, sub) = _now;
    final pct = (_progress * 100).round();
    final done = widget.stage == CvProcessingStage.done;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween(begin: 0.92, end: 1.0).animate(anim),
                child: child,
              ),
            ),
            child: SharkMascot(key: ValueKey(_role), role: _role, width: 168),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _CvPage(active: _active, isDone: _isDone),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                done
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.teal,
                        size: 18,
                      )
                    : const _Sonar(),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleSmall),
                      Text(
                        sub,
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) => SharkSwim(
                  value: _progress,
                  width: c.maxWidth,
                  finSize: 16,
                  semanticsLabel: 'Reading your CV',
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(
              '$pct%',
              style: text.titleSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        if (widget.found.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Found in your CV',
                  style: text.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                '${widget.found.length}',
                style: text.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < widget.found.length; i++)
            FadeInUp(
              delay: Duration(milliseconds: 180 * i),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _FoundTile(item: widget.found[i]),
              ),
            ),
        ],
      ],
    );
  }
}

/// A small CV page with four sections; the one being read glows.
class _CvPage extends StatelessWidget {
  const _CvPage({required this.active, required this.isDone});

  final int? active;
  final bool Function(int) isDone;

  static const _lines = [
    [0.7, 0.45],
    [0.85, 0.6, 0.72],
    [0.65, 0.4],
    [0.55, 0.75, 0.35],
  ];

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark;
    final paper = dark ? const Color(0xFFE9F0F6) : AppColors.white;
    const rule = Color(0xFFB4C0CC);
    const ruleDone = Color(0xFF9FD8C4);
    const label = Color(0xFF4B5D70);

    return ExcludeSemantics(
      child: Stack(
        children: [
          _paper(paper, dark, rule, ruleDone, label),
          // A teal line passes down the page while it is being read.
          if (active != null) const Positioned.fill(child: _ScanLine()),
        ],
      ),
    );
  }

  Widget _paper(
    Color paper,
    bool dark,
    Color rule,
    Color ruleDone,
    Color label,
  ) {
    return Builder(
      builder: (context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(
          color: paper,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(10),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(10),
            bottomRight: Radius.circular(10),
          ),
          border: dark ? null : Border.all(color: const Color(0xFFDCE3EA)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < _sections.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
                decoration: BoxDecoration(
                  color: active == i
                      ? AppColors.teal.withValues(alpha: 0.16)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: active == i
                        ? AppColors.teal.withValues(alpha: 0.7)
                        : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _sections[i].toUpperCase(),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                            color: active == i
                                ? const Color(0xFF0B6F80)
                                : isDone(i)
                                ? const Color(0xFF1F9A6A)
                                : label,
                          ),
                        ),
                        if (isDone(i)) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.check_rounded,
                            size: 11,
                            color: Color(0xFF1F9A6A),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    LayoutBuilder(
                      builder: (context, c) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final w in _lines[i])
                            Container(
                              margin: const EdgeInsets.only(bottom: 3),
                              width: c.maxWidth * w,
                              height: 3,
                              decoration: BoxDecoration(
                                color: isDone(i) ? ruleDone : rule,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScanLine extends StatefulWidget {
  const _ScanLine();

  @override
  State<_ScanLine> createState() => _ScanLineState();
}

class _ScanLineState extends State<_ScanLine>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_c.value);
          return Align(
            alignment: Alignment(0, -1 + 2 * t),
            child: Opacity(
              opacity: (1 - (2 * t - 1).abs() * 0.6),
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.teal.withValues(alpha: 0.25),
                      blurRadius: 6,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FoundTile extends StatelessWidget {
  const _FoundTile({required this.item});

  final CvFoundItem item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              item.tag,
              style: text.labelSmall?.copyWith(
                color: AppColors.teal,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (item.chips.isEmpty)
                  Text(item.value, style: text.titleSmall)
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final c in item.chips)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(c, style: text.bodySmall),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pulsing sonar dot next to "now reading".
class _Sonar extends StatefulWidget {
  const _Sonar();

  @override
  State<_Sonar> createState() => _SonarState();
}

class _SonarState extends State<_Sonar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    still ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 18,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 8 + 14 * _c.value,
              height: 8 + 14 * _c.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.teal.withValues(alpha: 0.45 * (1 - _c.value)),
              ),
            ),
            Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                color: AppColors.teal,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
