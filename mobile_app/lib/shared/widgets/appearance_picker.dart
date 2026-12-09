import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_mode_provider.dart';
import 'app_surface.dart';
import 'night_tide.dart';
import 'sea_sheet.dart';

/// "Appearance" setting: System, Light or Dark. Saved on this device.
class AppearancePicker extends ConsumerWidget {
  const AppearancePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final mode = ref.watch(themeModeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Text(
            'Appearance',
            style: text.labelMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ),
        AppSurface(
          elevated: false,
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              for (final (m, label, icon) in const [
                (ThemeMode.system, 'System', Icons.brightness_auto_outlined),
                (ThemeMode.light, 'Light', Icons.light_mode_outlined),
                (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
              ])
                Expanded(
                  child: _Option(
                    label: label,
                    icon: icon,
                    selected: mode == m,
                    onTap: (from) => _tideTo(context, ref, m, from),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.xs,
            0,
          ),
          child: Text(
            'System follows your device\'s light or dark setting.',
            style: text.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final ValueChanged<Offset> onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fg = selected ? AppColors.ink : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label appearance',
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.surfaceMuted : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(
            color: selected ? AppColors.borderStrong : Colors.transparent,
          ),
        ),
        child: InkWell(
          onTap: () => onTap(_centreOf(context)),
          customBorder: const RoundedRectangleBorder(
            borderRadius: AppRadius.mdAll,
          ),
          child: SizedBox(
            height: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: fg),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: text.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Label of a theme choice: "System", "Light" or "Dark".
String appearanceLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.system => 'System',
  ThemeMode.light => 'Light',
  ThemeMode.dark => 'Dark',
};

/// Bottom sheet to pick System, Light or Dark. Saved on this device.
Future<void> showAppearanceSheet(BuildContext context) {
  return showSeaSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (_) => const _AppearanceSheet(),
  );
}

class _AppearanceSheet extends ConsumerWidget {
  const _AppearanceSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final mode = ref.watch(themeModeProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          0,
          AppSpacing.screenHorizontal,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Theme', style: text.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'System follows your device\'s light or dark setting.',
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final (m, icon) in const [
              (ThemeMode.system, Icons.brightness_auto_outlined),
              (ThemeMode.light, Icons.light_mode_outlined),
              (ThemeMode.dark, Icons.dark_mode_outlined),
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon, color: AppColors.textSecondary),
                title: Text(appearanceLabel(m), style: text.titleSmall),
                selected: mode == m,
                trailing: mode == m
                    ? Icon(Icons.check_rounded, color: AppColors.ink)
                    : null,
                onTap: () {
                  final from = _centreOf(context);
                  final root = Navigator.of(
                    context,
                    rootNavigator: true,
                  ).context;
                  Navigator.of(context).pop();
                  _tideTo(root, ref, m, from);
                },
              ),
          ],
        ),
      ),
    );
  }
}

Offset _centreOf(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  return box == null || !box.hasSize
      ? Offset.zero
      : box.localToGlobal(box.size.center(Offset.zero));
}

/// Changes the theme with the night tide: the new background spreads out
/// from where the choice was tapped.
void _tideTo(BuildContext context, WidgetRef ref, ThemeMode m, Offset from) {
  final notifier = ref.read(themeModeProvider.notifier);
  if (ref.read(themeModeProvider) == m) return;
  final dark = switch (m) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system =>
      MediaQuery.platformBrightnessOf(context) == Brightness.dark,
  };
  if (dark == AppColors.isDark) {
    notifier.set(m);
    return;
  }
  nightTide(
    context,
    from: from,
    color: dark ? const Color(0xFF0B0F14) : const Color(0xFFF2F5F8),
    change: () => notifier.set(m),
  );
}
