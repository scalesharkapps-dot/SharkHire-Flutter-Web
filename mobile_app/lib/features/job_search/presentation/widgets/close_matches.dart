import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/models/job_summary.dart';
import '../../../../shared/widgets/shark_fin.dart';
import '../../../../shared/widgets/sonar_ping.dart';
import '../../../../shared/widgets/surface_in.dart';
import '../../../saved_jobs/presentation/widgets/saved_aware_job_card.dart';
import '../providers/explore_providers.dart';

/// Up to three jobs close to a search that found nothing: the same kind of
/// job in another place, or other jobs in the same city. Best match first.
List<JobSummary> closeMatches(
  List<JobSummary> jobs, {
  required String query,
  String? city,
}) {
  final words = {
    for (final w in query.toLowerCase().split(RegExp(r'[^a-z0-9+#]+')))
      if (w.length >= 2) w,
  };
  final c = city?.trim().toLowerCase();
  int score(JobSummary j) {
    final title = j.title.toLowerCase();
    final sameKind = words.where(title.contains).length;
    final sameCity = c != null && c.isNotEmpty
        ? j.location.toLowerCase().contains(c)
        : false;
    return sameKind * 2 + (sameCity ? 1 : 0);
  }

  final scored =
      [
        for (final j in jobs)
          if (score(j) > 0) (j, score(j)),
      ]..sort((a, b) {
        final s = b.$2.compareTo(a.$2);
        return s != 0
            ? s
            : (b.$1.matchScore ?? 0).compareTo(a.$1.matchScore ?? 0);
      });
  return [for (final (j, _) in scored.take(3)) j];
}

/// Under "No jobs match": the fin sends out sonar, then close matches
/// surface one by one. Shows nothing extra when there are none.
class CloseMatches extends ConsumerWidget {
  const CloseMatches({super.key, required this.query, this.city});

  final String query;
  final String? city;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final jobs = ref.watch(allJobsProvider).value ?? const [];
    final close = closeMatches(jobs, query: query, city: city);
    if (close.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SonarPing(size: 28, child: SharkFin(width: 16)),
              const SizedBox(width: AppSpacing.sm),
              Text('Close matches', style: text.titleSmall),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            city == null
                ? 'Similar jobs we found nearby in the list.'
                : 'The same kind of job elsewhere, or other jobs in this city.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (i, j) in close.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: SurfaceIn(
                delay: Duration(milliseconds: 700 + 160 * i),
                child: SavedAwareJobCard(job: j),
              ),
            ),
        ],
      ),
    );
  }
}
