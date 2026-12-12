import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class ScratchpadSketch extends StatelessWidget {
  const ScratchpadSketch({
    super.key,
    required this.strokes,
    required this.width,
    required this.height,
    this.strokeColors = const [],
    this.strokeWidths = const [],
    this.showHint = false,
  });

  final List<List<Offset>> strokes;
  final double width;
  final double height;
  final List<int> strokeColors;
  final List<double> strokeWidths;
  final bool showHint;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppSpacing.smallRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _ScratchpadSketchPainter(strokes, strokeColors, strokeWidths),
        child: showHint && strokes.isEmpty
            ? const Center(
                child: Text(
                  'Sentuh dan geser untuk menggambar',
                  style: TextStyle(color: AppColors.mutedInk, fontSize: 12),
                ),
              )
            : null,
      ),
    );
  }
}

class _ScratchpadSketchPainter extends CustomPainter {
  const _ScratchpadSketchPainter(
    this.strokes,
    this.strokeColors,
    this.strokeWidths,
  );

  final List<List<Offset>> strokes;
  final List<int> strokeColors;
  final List<double> strokeWidths;

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index < strokes.length; index++) {
      final stroke = strokes[index];
      if (stroke.isEmpty) continue;
      final paint = Paint()
        ..color = Color(
          index < strokeColors.length ? strokeColors[index] : 0xFF000000,
        )
        ..strokeWidth = index < strokeWidths.length ? strokeWidths[index] : 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final points = stroke
          .map((point) => Offset(point.dx * size.width, point.dy * size.height))
          .toList();
      if (points.length == 1) {
        canvas.drawCircle(
          points.single,
          paint.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }

      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScratchpadSketchPainter oldDelegate) =>
      oldDelegate.strokes != strokes ||
      oldDelegate.strokeColors != strokeColors ||
      oldDelegate.strokeWidths != strokeWidths;
}
