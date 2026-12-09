import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';

import '../../../../core/utils/feedback.dart';
import '../../../../shared/models/job_summary.dart';
import '../../../../shared/widgets/card_grow_page.dart';
import '../../../../shared/widgets/job_card.dart';
import '../../../../shared/widgets/shark_fin.dart';
import '../providers/hidden_jobs_provider.dart';
import '../providers/saved_jobs_provider.dart';
import 'job_quick_actions.dart';

/// [JobCard] wired to the saved-jobs state, with save/undo feedback.
/// Use this anywhere a job appears so bookmarking behaves identically.
class SavedAwareJobCard extends ConsumerWidget {
  const SavedAwareJobCard({super.key, required this.job});

  final JobSummary job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSaved = ref.watch(
      savedJobIdsProvider.select((ids) => ids.contains(job.id)),
    );
    final notifier = ref.read(savedJobIdsProvider.notifier);

    return JobCard(
      job: job,
      isSaved: isSaved,
      onTap: () {
        CardOrigin.remember(context, job.id);
        context.push(AppRoutes.jobDetails(job.id));
      },
      onLongPress: () => showJobQuickActions(
        context,
        job: job,
        isSaved: isSaved,
        // Feedback first: hiding or unsaving can remove this card.
        onSave: () {
          AppFeedback.show(
            context,
            isSaved ? 'Removed from saved jobs' : 'Saved to your jobs',
            actionLabel: 'Undo',
            onAction: () => notifier.toggle(job.id),
          );
          notifier.toggle(job.id);
        },
        onHide: () {
          final hidden = ref.read(hiddenJobIdsProvider.notifier);
          AppFeedback.show(
            context,
            'Job hidden',
            actionLabel: 'Undo',
            onAction: () => hidden.unhide(job.id),
          );
          hidden.hide(job.id);
        },
        onShared: () => AppFeedback.show(context, 'Link copied'),
      ),
      onToggleSave: () {
        notifier.toggle(job.id);
        // A fin swims from the card to the Saved tab.
        if (!isSaved) flyFinToTab(context);
        AppFeedback.show(
          context,
          isSaved ? 'Removed from saved jobs' : 'Saved to your jobs',
          actionLabel: 'Undo',
          onAction: () => notifier.toggle(job.id),
        );
      },
    );
  }
}
