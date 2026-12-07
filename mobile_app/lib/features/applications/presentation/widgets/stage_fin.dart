import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/shark_fin.dart';
import '../../data/models/application.dart';

/// A fin that swims along an application's stages to the one it has
/// reached, each time the application is shown. Sits above a row of
/// [count] equal segments.
class StageFin extends StatelessWidget {
  const StageFin({
    super.key,
    required this.index,
    required this.count,
    this.gap = 4,
    this.finWidth = 18,
  });

  final int index;
  final int count;

  /// Space between the segments below.
  final double gap;
  final double finWidth;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final finHeight = finWidth * 16 / 24;
    return ExcludeSemantics(
      child: SizedBox(
        height: finHeight,
        child: LayoutBuilder(
          builder: (context, box) {
            final slot = (box.maxWidth - gap * (count - 1)) / count;
            double leftFor(double i) =>
                i * (slot + gap) + slot / 2 - finWidth / 2;
            return TweenAnimationBuilder<double>(
              tween: Tween(
                begin: still ? index.toDouble() : 0,
                end: index.toDouble(),
              ),
              duration: Duration(milliseconds: 500 + 220 * index),
              curve: Curves.easeInOutCubic,
              builder: (context, v, child) => Stack(
                clipBehavior: Clip.none,
                children: [Positioned(left: leftFor(v), top: 0, child: child!)],
              ),
              child: SharkFin(width: finWidth),
            );
          },
        ),
      ),
    );
  }
}

/// Where [a] stands in [applicationFlow], or null once it ended (rejected,
/// withdrawn) and no fin should show.
int? stageIndexOf(JobApplication a) {
  final i = applicationFlow.indexOf(a.status);
  return i < 0 ? null : i;
}
