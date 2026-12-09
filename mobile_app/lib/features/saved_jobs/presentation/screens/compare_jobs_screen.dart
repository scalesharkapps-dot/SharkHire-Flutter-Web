import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../shared/models/job_summary.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/company_logo.dart';
import '../../../job_details/data/repositories/job_details_repository.dart';
import '../../../resume/presentation/providers/cv_provider.dart';
import '../../../../shared/widgets/sea_sheet.dart';

/// Pick two saved jobs, then see them side by side.
Future<void> showCompareJobsPicker(
  BuildContext context,
  List<JobSummary> saved,
) {
  return showSeaSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (_) => _ComparePicker(saved: saved, host: context),
  );
}

class _ComparePicker extends StatefulWidget {
  const _ComparePicker({required this.saved, required this.host});

  final List<JobSummary> saved;
  final BuildContext host;

  @override
  State<_ComparePicker> createState() => _ComparePickerState();
}

class _ComparePickerState extends State<_ComparePicker> {
  final _picked = <JobSummary>[];

  void _toggle(JobSummary j) => setState(() {
    if (_picked.remove(j)) return;
    if (_picked.length == 2) _picked.removeAt(0);
    _picked.add(j);
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            0,
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Compare two jobs', style: text.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Choose two saved jobs',
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final j in widget.saved)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _picked.contains(j),
                        onChanged: (_) => _toggle(j),
                        title: Text(
                          j.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${j.companyName} · ${j.location}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: _picked.length == 2
                    ? () {
                        Navigator.of(context).pop();
                        Navigator.of(widget.host).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                CompareJobsScreen(a: _picked[0], b: _picked[1]),
                          ),
                        );
                      }
                    : null,
                child: Text(
                  _picked.length == 2
                      ? 'Compare'
                      : 'Choose ${2 - _picked.length} more',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two jobs side by side: fit, skills, salary, place and type.
class CompareJobsScreen extends ConsumerWidget {
  const CompareJobsScreen({super.key, required this.a, required this.b});

  final JobSummary a;
  final JobSummary b;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final mine = {
      for (final k in ref.watch(cvProvider).profile?.skills ?? const [])
        k.toLowerCase(),
    };

    (int, int)? skillsOf(JobSummary j) {
      final skills = ref.watch(jobSkillsProvider(j.id)).value;
      if (skills == null || skills.isEmpty) return null;
      return (
        skills.where((k) => mine.contains(k.toLowerCase())).length,
        skills.length,
      );
    }

    final sa = skillsOf(a);
    final sb = skillsOf(b);
    String posted(JobSummary j) {
      final age = DateFormatters.relativeAge(j.postedAt);
      return age == 'Just now' ? 'Today' : '$age ago';
    }

    // (label, value for a, value for b, which side is better: -1 a, 1 b)
    final rows = <(String, String, String, int)>[
      (
        'Fit',
        a.matchScore == null ? 'Not rated' : '${a.matchScore}%',
        b.matchScore == null ? 'Not rated' : '${b.matchScore}%',
        _better(a.matchScore, b.matchScore),
      ),
      (
        'Your skills',
        sa == null ? '…' : '${sa.$1} of ${sa.$2}',
        sb == null ? '…' : '${sb.$1} of ${sb.$2}',
        sa == null || sb == null
            ? 0
            : _better(sa.$1 * 100 ~/ sa.$2, sb.$1 * 100 ~/ sb.$2),
      ),
      (
        'Salary',
        a.salaryLabel ?? 'Not stated',
        b.salaryLabel ?? 'Not stated',
        0,
      ),
      ('Place', a.location, b.location, 0),
      ('Work mode', a.workMode.label, b.workMode.label, 0),
      ('Type', a.employmentType.label, b.employmentType.label, 0),
      ('Posted', posted(a), posted(b), 0),
    ];

    final good = AppColors.isDark ? AppColors.teal : AppColors.ocean;
    TextStyle? cell(bool best) => text.bodyMedium?.copyWith(
      fontWeight: best ? FontWeight.w600 : FontWeight.w400,
      color: best ? good : AppColors.ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    Widget head(JobSummary j) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CompanyLogo(name: j.companyName, size: 36),
        const SizedBox(height: AppSpacing.sm),
        Text(
          j.title,
          style: text.titleSmall,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          j.companyName,
          style: text.bodySmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Compare jobs')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: [
              AppSurface(
                elevated: false,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(width: 92),
                        Expanded(child: head(a)),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: head(b)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final (label, va, vb, best) in rows) ...[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 92,
                              child: Text(
                                label,
                                style: text.bodyMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Expanded(child: Text(va, style: cell(best < 0))),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: Text(vb, style: cell(best > 0))),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Teal marks the stronger side for fit and skills.',
                style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static int _better(int? x, int? y) {
    if (x == null || y == null || x == y) return 0;
    return x > y ? -1 : 1;
  }
}
