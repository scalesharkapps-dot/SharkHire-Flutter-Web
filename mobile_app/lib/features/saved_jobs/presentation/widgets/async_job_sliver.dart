import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/models/job_summary.dart';
import '../../../../shared/widgets/fade_in_up.dart';
import '../../../../shared/widgets/skeleton.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/surface_in.dart';
import '../providers/hidden_jobs_provider.dart';
import 'saved_aware_job_card.dart';
import 'swipeable_job_card.dart';

/// One sliver that renders an async job list with consistent loading,
/// error, empty and data states. Used by Home, Explore and Saved so every
/// job list in the app behaves the same.
class AsyncJobSliver extends ConsumerWidget {
  const AsyncJobSliver({
    super.key,
    required this.value,
    required this.onRetry,
    required this.empty,
    this.skeletonCount = 2,
    this.fillRemaining = false,
    this.padding = AppSpacing.screenPadding,
    this.loadingHeader,
    this.swipeActions = false,
    this.footer,
    this.intro = false,
  });

  final AsyncValue<List<JobSummary>> value;
  final VoidCallback onRetry;

  /// Shown when the list is empty (usually an [EmptyStateView]).
  final Widget empty;
  final int skeletonCount;

  /// Centre empty/error states in the remaining viewport (full-page lists).
  final bool fillRemaining;
  final EdgeInsetsGeometry padding;

  /// Shown above the skeleton cards while loading (e.g. the search shark).
  final Widget? loadingHeader;

  /// Swipe right to save, left to hide (Home and Explore). Hidden jobs are
  /// left out of the list.
  final bool swipeActions;

  /// Shown under a non-empty list (e.g. [EndOfList]).
  final Widget? footer;

  /// First visit: the cards surface one by one with a small bounce,
  /// instead of the usual quick fade.
  final bool intro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = swipeActions
        ? ref.watch(hiddenJobIdsProvider)
        : const <String>{};
    Widget state(Widget child) => fillRemaining
        ? SliverFillRemaining(hasScrollBody: false, child: child)
        : SliverPadding(
            padding: padding,
            sliver: SliverToBoxAdapter(child: child),
          );

    return value.when(
      loading: () => SliverPadding(
        padding: padding,
        sliver: SliverToBoxAdapter(
          child: loadingHeader == null
              ? JobListSkeleton(count: skeletonCount)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    loadingHeader!,
                    JobListSkeleton(count: skeletonCount),
                  ],
                ),
        ),
      ),
      error: (e, _) => state(
        ErrorStateView(
          compact: !fillRemaining,
          // The server's own wording for a refused request ("The submitted
          // data is invalid") means nothing to a job seeker.
          message: e is ValidationException
              ? "We couldn't load these jobs. Change a filter or try again."
              : friendlyErrorMessage(e),
          onRetry: onRetry,
        ),
      ),
      data: (all) {
        final jobs = hidden.isEmpty
            ? all
            : [
                for (final j in all)
                  if (!hidden.contains(j.id)) j,
              ];
        if (jobs.isEmpty) return state(empty);
        return SliverPadding(
          padding: padding,
          sliver: SliverList.separated(
            itemCount: jobs.length + (footer == null ? 0 : 1),
            separatorBuilder: (_, i) => SizedBox(
              height: i == jobs.length - 1 ? AppSpacing.xxl : AppSpacing.md,
            ),
            itemBuilder: (context, i) => i == jobs.length
                ? footer!
                : _entrance(
                    i,
                    jobs[i].id,
                    swipeActions
                        ? SwipeableJobCard(job: jobs[i])
                        : SavedAwareJobCard(job: jobs[i]),
                  ),
          ),
        );
      },
    );
  }

  Widget _entrance(int i, String id, Widget card) => intro
      ? SurfaceIn(
          key: ValueKey('intro-$id'),
          delay: Duration(milliseconds: 150 * i.clamp(0, 6)),
          child: card,
        )
      : FadeInUp(
          key: ValueKey(id),
          delay: Duration(milliseconds: 60 * i.clamp(0, 6)),
          child: card,
        );
}
