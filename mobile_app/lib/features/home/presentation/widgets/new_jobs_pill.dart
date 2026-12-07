import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/shark_fin.dart';

/// "3 new jobs": drops in from the top when fresh jobs arrive while you're
/// scrolled down; tapping it goes up to them. Hidden when [count] is 0.
class NewJobsPill extends StatelessWidget {
  const NewJobsPill({super.key, required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = count > 0;
    return IgnorePointer(
      ignoring: !shown,
      child: AnimatedSlide(
        offset: shown ? Offset.zero : const Offset(0, -2.5),
        duration: const Duration(milliseconds: 320),
        curve: shown ? Curves.easeOutBack : Curves.easeInCubic,
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: Semantics(
            button: true,
            liveRegion: shown,
            child: Material(
              color: AppColors.navy,
              shape: const StadiumBorder(),
              elevation: 3,
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SharkFin(width: 16, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(
                        count == 1 ? '1 new job' : '$count new jobs',
                        style: text.labelLarge?.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
