import 'package:material_ui/material_ui.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Hero tag shared by the splash logo and the welcome page logo, so the
/// logo glides from one to the other instead of the page cutting over.
const brandMarkHeroTag = 'brand-mark';

/// The official Scale Shark shark mark.
///
/// The artwork has a transparent background, so it sits on any surface.
/// [framed] = true puts it on a white tile, for headers that want a badge.
class SharkMark extends StatelessWidget {
  const SharkMark({super.key, this.size = 40, this.framed = false});

  final double size;
  final bool framed;

  /// The exact image provider this widget renders at [size]. Pass it to
  /// `precacheImage` so the logo is decoded before it animates in.
  static ImageProvider providerFor(BuildContext context, double size) {
    // Small sizes use the 128px mark; large sizes use the full-resolution logo.
    final asset = size <= 48
        ? AssetPaths.scaleSharkMark
        : AssetPaths.scaleSharkLogo;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ResizeImage(AssetImage(asset), width: (size * dpr).round());
  }

  @override
  Widget build(BuildContext context) {
    final image = Image(
      image: providerFor(context, size),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Scale Shark logo',
    );

    if (!framed) return image;

    return Container(
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: image,
    );
  }
}

/// The shark mark on its own (transparent background) for dark screens such
/// as the splash, with an optional soft cyan halo behind it.
class SharkBadge extends StatelessWidget {
  const SharkBadge({super.key, this.size = 120, this.glow = false});

  final double size;

  /// Soft cyan halo. Off by default: the brand mark stands on its own.
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: glow
          ? BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.cyan.withValues(alpha: 0.3),
                  blurRadius: size * 0.35,
                  spreadRadius: -size * 0.1,
                ),
              ],
            )
          : null,
      child: SharkMark(size: size),
    );
  }
}

/// "SharkHire" wordmark in Archivo Black: "Shark" in navy (or white when
/// [onDark] is true) followed by "Hire" in teal.
class SharkHireWordmark extends StatelessWidget {
  const SharkHireWordmark({super.key, this.fontSize = 28, this.onDark = false});

  final double fontSize;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: AppFonts.display,
      fontSize: fontSize,
      height: 1,
      letterSpacing: -0.02 * fontSize,
      color: onDark ? AppColors.white : AppColors.ink,
    );
    // A logotype: announced as one image, exempt from text-contrast rules.
    return Semantics(
      image: true,
      label: 'SharkHire',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: style,
          children: const [
            TextSpan(text: 'Shark'),
            TextSpan(
              text: 'Hire',
              style: TextStyle(color: AppColors.teal),
            ),
          ],
        ),
      ),
    );
  }
}
