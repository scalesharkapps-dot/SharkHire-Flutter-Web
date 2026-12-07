import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/feedback.dart';
import '../../../../shared/models/job_summary.dart';
import '../../../../shared/widgets/shark_fin.dart';
import '../providers/hidden_jobs_provider.dart';
import '../providers/saved_jobs_provider.dart';
import 'saved_aware_job_card.dart';

/// A job card you can swipe: right saves it (the card springs back), left
/// hides it from your lists on this device, with Undo.
class SwipeableJobCard extends ConsumerWidget {
  const SwipeableJobCard({super.key, required this.job});

  final JobSummary job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSaved = ref.watch(
      savedJobIdsProvider.select((ids) => ids.contains(job.id)),
    );
    final text = Theme.of(context).textTheme;

    Widget under({
      required Alignment align,
      required Color color,
      required Color ink,
      required Widget icon,
      required String label,
    }) => DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: AppRadius.lgAll),
      child: Align(
        alignment: align,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(width: AppSpacing.sm),
              Text(label, style: text.labelLarge?.copyWith(color: ink)),
            ],
          ),
        ),
      ),
    );

    final ocean = AppColors.isDark ? AppColors.teal : AppColors.ocean;

    return Dismissible(
      key: ValueKey('swipe-${job.id}'),
      dismissThresholds: const {
        DismissDirection.startToEnd: 0.3,
        DismissDirection.endToStart: 0.4,
      },
      background: under(
        align: Alignment.centerLeft,
        color: AppColors.oceanTint,
        ink: ocean,
        icon: const SharkFin(width: 22),
        label: isSaved ? 'Saved already' : 'Save',
      ),
      secondaryBackground: under(
        align: Alignment.centerRight,
        color: AppColors.surfaceMuted,
        ink: AppColors.textSecondary,
        icon: Icon(
          Icons.visibility_off_outlined,
          size: 18,
          color: AppColors.textSecondary,
        ),
        label: 'Hide',
      ),
      confirmDismiss: (direction) async {
        HapticFeedback.selectionClick();
        if (direction == DismissDirection.startToEnd) {
          // Saving keeps the card in the list.
          if (!isSaved) {
            ref.read(savedJobIdsProvider.notifier).toggle(job.id);
            flyFinToTab(context);
            AppFeedback.show(
              context,
              'Saved to your jobs',
              actionLabel: 'Undo',
              onAction: () =>
                  ref.read(savedJobIdsProvider.notifier).toggle(job.id),
            );
          }
          return false;
        }
        return true;
      },
      onDismissed: (_) {
        final hidden = ref.read(hiddenJobIdsProvider.notifier)..hide(job.id);
        AppFeedback.show(
          context,
          'Job hidden',
          actionLabel: 'Undo',
          onAction: () => hidden.unhide(job.id),
        );
      },
      child: SavedAwareJobCard(job: job),
    );
  }
}
