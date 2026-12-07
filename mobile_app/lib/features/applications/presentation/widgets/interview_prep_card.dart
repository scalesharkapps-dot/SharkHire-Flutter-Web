import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/models/job_summary.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../job_details/data/repositories/job_details_repository.dart';
import '../../../resume/presentation/providers/cv_provider.dart';
import '../../data/models/application.dart';

/// Shown once an application is shortlisted or at interview: likely
/// questions for this role, and the job's skills that aren't on the CV
/// yet. Written on the phone from the job's own details; nothing is sent.
class InterviewPrepCard extends ConsumerWidget {
  const InterviewPrepCard({super.key, required this.application});

  final JobApplication application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final job = application.job;
    final skills = ref.watch(jobSkillsProvider(job.id)).value ?? const [];
    final mine = {
      for (final k in ref.watch(cvProvider).profile?.skills ?? const [])
        k.toLowerCase(),
    };
    final brushUp = [
      for (final k in skills)
        if (!mine.contains(k.toLowerCase())) k,
    ].take(4).toList();

    final questions = [
      'Tell me about yourself, and why ${job.companyName}?',
      if (skills.isNotEmpty)
        'Walk me through a project where you used ${skills.first}.',
      if (skills.length > 1)
        'How would you explain ${skills[1]} to someone new to it?',
      'What would you do in your first month as ${job.title}?',
      'Tell me about a time something went wrong at work and how you fixed it.',
    ];

    return AppSurface(
      elevated: false,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            application.status == ApplicationStatus.interview
                ? 'Get ready for the interview'
                : 'You were shortlisted. Get ready',
            style: text.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Questions employers often ask for this kind of role',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < questions.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    child: Text(
                      '${i + 1}',
                      style: text.labelLarge?.copyWith(
                        color: AppColors.isDark
                            ? AppColors.teal
                            : AppColors.ocean,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Expanded(child: Text(questions[i], style: text.bodyMedium)),
                ],
              ),
            ),
          if (brushUp.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.md),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Brush up on: '),
                  TextSpan(
                    text: brushUp.join(', '),
                    style: TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
