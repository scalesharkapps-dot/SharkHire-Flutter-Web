import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'focus_fin.dart';
import 'shark_fin.dart';

/// Small uppercase label shown above inputs (as in the guide mockups).
class FieldLabel extends StatelessWidget {
  const FieldLabel(
    this.text, {
    super.key,
    this.optional = false,
    this.sentenceCase = false,
  });

  final String text;
  final bool optional;

  /// Shows the label as written ("Email") instead of uppercase.
  final bool sentenceCase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final style = sentenceCase
        ? theme.labelMedium?.copyWith(color: AppColors.textSecondary)
        : theme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            letterSpacing: 0.8,
          );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: sentenceCase ? text : text.toUpperCase()),
            if (optional)
              TextSpan(
                text: sentenceCase ? '  optional' : '  OPTIONAL',
                style: style?.copyWith(color: AppColors.textTertiary),
              ),
          ],
        ),
        style: style,
      ),
    );
  }
}

/// Labelled text input used by every form in the app.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.validator,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.prefixIcon,
    this.suffix,
    this.obscureText = false,
    this.onSubmitted,
    this.onChanged,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.enabled = true,
    this.optional = false,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.initialValue,
    this.sentenceCaseLabel = false,
    this.focusNode,
  });

  final String label;

  /// Label as written ("Email") instead of uppercase.
  final bool sentenceCaseLabel;
  final FocusNode? focusNode;
  final TextEditingController? controller;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool obscureText;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final bool enabled;
  final bool optional;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final String? initialValue;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FieldLabel(label, optional: optional, sentenceCase: sentenceCaseLabel),
        FocusFin(
          child: TextFormField(
            controller: controller,
            focusNode: focusNode,
            initialValue: initialValue,
            validator: validator,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            autofillHints: autofillHints,
            obscureText: obscureText,
            onFieldSubmitted: onSubmitted,
            onChanged: onChanged,
            maxLines: obscureText ? 1 : maxLines,
            minLines: minLines,
            maxLength: maxLength,
            enabled: enabled,
            textCapitalization: textCapitalization,
            inputFormatters: inputFormatters,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: prefixIcon == null
                  ? null
                  : Icon(prefixIcon, size: 20),
              suffixIcon: suffix,
            ),
          ),
        ),
      ],
    );
  }
}

/// Password input with a show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Password',
    this.validator,
    this.onSubmitted,
    this.onChanged,
    this.textInputAction = TextInputAction.done,
    this.autofillHints = const [AutofillHints.password],
    this.sentenceCaseLabel = false,
    this.focusNode,
  });

  final TextEditingController controller;
  final String label;
  final FocusNode? focusNode;

  /// Label as written ("Password") instead of uppercase.
  final bool sentenceCaseLabel;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;
  final Iterable<String> autofillHints;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: widget.label,
      sentenceCaseLabel: widget.sentenceCaseLabel,
      controller: widget.controller,
      focusNode: widget.focusNode,
      validator: widget.validator,
      obscureText: _hidden,
      prefixIcon: Icons.lock_outline_rounded,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      onChanged: widget.onChanged,
      suffix: IconButton(
        tooltip: _hidden ? 'Show password' : 'Hide password',
        icon: Icon(
          _hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 20,
        ),
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    );
  }
}

/// Full-width primary button. While [loading] it shrinks into a round
/// button with a fin circling inside; with [done] it grows back green with
/// a tick and [doneLabel].
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.done = false,
    this.doneLabel = 'Done',
    this.icon,
    this.style,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool done;
  final String doneLabel;
  final IconData? icon;
  final ButtonStyle? style;

  static const double _round = 52;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = still ? Duration.zero : const Duration(milliseconds: 320);
    final busy = loading && !done;

    final Widget content;
    if (done) {
      content = Row(
        key: const ValueKey('done'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(doneLabel, overflow: TextOverflow.ellipsis)),
        ],
      );
    } else if (busy) {
      content = Builder(
        key: const ValueKey('spinner'),
        builder: (context) => _FinOrbit(
          color: DefaultTextStyle.of(context).style.color ?? AppColors.white,
        ),
      );
    } else {
      content = Row(
        key: const ValueKey('label'),
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      );
    }

    var buttonStyle = (style ?? const ButtonStyle()).copyWith(
      padding: busy ? const WidgetStatePropertyAll(EdgeInsets.zero) : null,
      minimumSize: busy
          ? const WidgetStatePropertyAll(Size(_round, _round))
          : null,
      shape: busy ? const WidgetStatePropertyAll(StadiumBorder()) : null,
    );
    if (done) {
      buttonStyle = buttonStyle.copyWith(
        backgroundColor: WidgetStatePropertyAll(AppColors.success),
        foregroundColor: const WidgetStatePropertyAll(Colors.white),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final full = box.maxWidth.isFinite ? box.maxWidth : 320.0;
        // heightFactor 1: only as tall as the button, even in a bottom bar.
        return Align(
          heightFactor: 1,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeInOutCubic,
            width: busy ? _round : full,
            child: Semantics(
              button: true,
              label: busy
                  ? '$label, in progress'
                  : done
                  ? doneLabel
                  : label,
              excludeSemantics: busy,
              child: FilledButton(
                onPressed: busy || done ? () {} : onPressed,
                style: buttonStyle,
                child: AnimatedSwitcher(
                  duration: still ? Duration.zero : AppDurations.fast,
                  child: content,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A small fin circling, the round loading button's spinner.
class _FinOrbit extends StatefulWidget {
  const _FinOrbit({required this.color});

  final Color color;

  @override
  State<_FinOrbit> createState() => _FinOrbitState();
}

class _FinOrbitState extends State<_FinOrbit>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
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
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 30,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.color.withValues(alpha: 0.25),
              width: 2,
            ),
          ),
        ),
        RotationTransition(
          turns: _c,
          child: Align(
            alignment: Alignment.topCenter,
            child: Transform.translate(
              offset: const Offset(0, -5),
              child: SharkFin(width: 14, color: widget.color),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Wrap of selectable chips for one or many values.
class ChoiceChipGroup<T> extends StatelessWidget {
  const ChoiceChipGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.labelOf,
    this.multiSelect = true,
  });

  final List<T> options;
  final Set<T> selected;
  final ValueChanged<Set<T>> onChanged;
  final String Function(T) labelOf;
  final bool multiSelect;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final o in options)
          FilterChip(
            label: Text(labelOf(o)),
            selected: selected.contains(o),
            showCheckmark: false,
            labelStyle: text.labelMedium?.copyWith(
              color: selected.contains(o) ? AppColors.onInk : AppColors.ink,
            ),
            side: BorderSide(
              color: selected.contains(o) ? AppColors.ink : AppColors.border,
            ),
            onSelected: (on) {
              if (!multiSelect) {
                onChanged({o});
                return;
              }
              final next = {...selected};
              on ? next.add(o) : next.remove(o);
              onChanged(next);
            },
          ),
      ],
    );
  }
}

enum BannerTone { info, success, warning, error }

/// Tinted inline message (errors, privacy notes, confirmations).
class InlineBanner extends StatelessWidget {
  const InlineBanner({
    super.key,
    required this.message,
    this.tone = BannerTone.info,
    this.title,
    this.showMark = true,
  });

  final String message;
  final String? title;
  final BannerTone tone;

  /// Shows the small tinted status tile; off for quiet notes.
  final bool showMark;

  @override
  Widget build(BuildContext context) {
    // Quiet card: neutral surface and hairline border; colour lives only in
    // the small status mark, so the words stay calm and readable.
    final (tint, mark, icon) = switch (tone) {
      BannerTone.info => (
        AppColors.oceanTint,
        AppColors.ocean,
        Icons.info_outline_rounded,
      ),
      BannerTone.success => (
        AppColors.successTint,
        AppColors.success,
        Icons.check_rounded,
      ),
      BannerTone.warning => (
        AppColors.warningTint,
        AppColors.warning,
        Icons.priority_high_rounded,
      ),
      BannerTone.error => (
        AppColors.errorTint,
        AppColors.error,
        Icons.error_outline_rounded,
      ),
    };
    final text = Theme.of(context).textTheme;
    final hasTitle = title != null;
    return Semantics(
      liveRegion: tone == BannerTone.error,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showMark) ...[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(icon, size: 16, color: mark),
              ),
              const SizedBox(width: AppSpacing.md),
            ] else
              const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Padding(
                // Centres a one-line message on the 28px mark.
                padding: EdgeInsets.only(
                  top: !showMark ? 0 : (hasTitle ? 2 : 4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasTitle) ...[
                      Text(
                        title!,
                        style: text.titleSmall?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      message,
                      style: text.bodyMedium?.copyWith(
                        color: hasTitle
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
