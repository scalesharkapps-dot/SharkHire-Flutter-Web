import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../providers/explore_providers.dart';

/// What the results are filtered by, right under the search bar. A filter
/// you switch on rises into this row; tapping one here removes it.
class ActiveFilterChips extends StatelessWidget {
  const ActiveFilterChips({
    super.key,
    required this.city,
    required this.filters,
    required this.onClearCity,
    required this.onRemove,
  });

  final String? city;
  final List<ExploreFilter> filters;
  final VoidCallback onClearCity;
  final ValueChanged<ExploreFilter> onRemove;

  @override
  Widget build(BuildContext context) {
    final items = <(String, IconData?, VoidCallback)>[
      if (city != null) (city!, Icons.place_outlined, onClearCity),
      for (final f in filters) (f.label, null, () => onRemove(f)),
    ];
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topLeft,
      child: items.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final (label, icon, onTap) in items)
                    _RisingChip(
                      key: ValueKey(label),
                      label: label,
                      icon: icon,
                      onTap: onTap,
                    ),
                ],
              ),
            ),
    );
  }
}

class _RisingChip extends StatelessWidget {
  const _RisingChip({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ink = AppColors.isDark ? AppColors.teal : AppColors.ocean;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - t)),
          child: Transform.scale(scale: 0.9 + 0.1 * t, child: child),
        ),
      ),
      child: Semantics(
        button: true,
        label: 'Remove filter $label',
        excludeSemantics: true,
        child: Material(
          color: AppColors.oceanTint,
          borderRadius: AppRadius.mdAll,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.mdAll,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 14, color: ink),
                    const SizedBox(width: 4),
                  ],
                  Text(label, style: text.labelMedium?.copyWith(color: ink)),
                  const SizedBox(width: 2),
                  Icon(Icons.close_rounded, size: 14, color: ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
