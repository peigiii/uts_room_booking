import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class CampusIllustration extends StatelessWidget {
  const CampusIllustration({super.key, this.width = 176});
  final double width;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: width,
    child: CustomPaint(painter: _CampusPainter()),
  );
}

class _CampusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = AppColors.tonal;
    final line = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSpacing.illustrationStroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(AppSpacing.radius)), fill);
    canvas.save();
    canvas.scale(size.width, size.height);
    line.strokeWidth = AppSpacing.illustrationStroke / size.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(.17, .3, .25, .48),
        Radius.circular(AppSpacing.illustrationStroke / size.width),
      ),
      line,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(.46, .48, .29, .3),
        Radius.circular(AppSpacing.illustrationStroke / size.width),
      ),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(.45, .47)
        ..lineTo(.605, .36)
        ..lineTo(.76, .47),
      line,
    );
    for (final x in [.23, .33]) {
      for (final y in [.38, .5]) {
        canvas.drawRect(Rect.fromLTWH(x, y, .04, .05), line);
      }
    }
    for (final x in [.52, .65]) {
      canvas.drawRect(Rect.fromLTWH(x, .56, .04, .05), line);
    }
    canvas.drawRect(const Rect.fromLTWH(.27, .67, .05, .11), line);
    canvas.drawCircle(const Offset(.83, .53), .07, line);
    canvas.drawLine(const Offset(.83, .6), const Offset(.83, .78), line);
    canvas.drawLine(const Offset(.1, .78), const Offset(.9, .78), line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
