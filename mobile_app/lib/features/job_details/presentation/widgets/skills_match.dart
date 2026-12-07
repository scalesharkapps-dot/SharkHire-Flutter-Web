import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/company_logo.dart';

/// The job's skills: the ones on your CV fill in green one after another,
/// the rest stay outlined as the gap, with a short tip about them.
class SkillsMatch extends StatefulWidget {
  const SkillsMatch({
    super.key,
    required this.skills,
    required this.mySkills,
    required this.hasCv,
  });

  final List<String> skills;

  /// The seeker's skills, lower case.
  final Set<String> mySkills;
  final bool hasCv;

  @override
  State<SkillsMatch> createState() => _SkillsMatchState();
}

class _SkillsMatchState extends State<SkillsMatch>
    with SingleTickerProviderStateMixin {
  static const _step = 140;

  late final _c = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: 400 + _step * widget.skills.length.clamp(0, 12),
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _c.value = 1;
    } else if (_c.value == 0 && !_c.isAnimating) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool _has(String k) => widget.mySkills.contains(k.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final skills = widget.skills;
    final have = skills.where(_has).length;
    final missing = skills.where((k) => !_has(k)).toList();
    final total = _c.duration!.inMilliseconds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.hasCv && skills.isNotEmpty) ...[
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'You have '),
                TextSpan(
                  text: '$have of ${skills.length}',
                  style: TextStyle(
                    color: AppColors.isDark ? AppColors.teal : AppColors.ocean,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                TextSpan(text: skills.length == 1 ? ' skill' : ' skills'),
              ],
            ),
            style: text.titleSmall,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (var i = 0; i < skills.length; i++)
                if (_has(skills[i]) &&
                    _c.value * total >= 200 + _step * i.clamp(0, 12))
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.85, end: 1),
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    builder: (context, s, child) =>
                        Transform.scale(scale: s, child: child),
                    child: InfoPill(
                      label: skills[i],
                      icon: Icons.check_rounded,
                      background: AppColors.successTint,
                      foreground: AppColors.success,
                    ),
                  )
                else
                  InfoPill(label: skills[i], bordered: true),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          !widget.hasCv
              ? 'Green skills are on your CV.'
              : missing.isEmpty
              ? 'Every skill they ask for is on your CV.'
              : 'Green skills are on your CV. If you know '
                    '${_names(missing)}, add ${missing.length == 1 ? 'it' : 'them'} to your CV.',
          style: text.bodySmall,
        ),
      ],
    );
  }

  static String _names(List<String> s) => switch (s.length) {
    1 => s[0],
    2 => '${s[0]} or ${s[1]}',
    _ => '${s[0]}, ${s[1]} or ${s.length - 2} more',
  };
}
