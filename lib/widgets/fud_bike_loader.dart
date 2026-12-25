import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/fud_colors.dart';

/// Smooth animated campus motorcycle loader with moving road dashes and subtle suspension glide.
class FudBikeLoader extends StatefulWidget {
  const FudBikeLoader({
    super.key,
    this.width = 112,
    this.height = 56,
    this.bikeColor = FudColors.primary,
    this.accentColor = FudColors.accent,
    this.trackColor = FudColors.outlineVariant,
  });

  final double width;
  final double height;
  final Color bikeColor;
  final Color accentColor;
  final Color trackColor;

  @override
  State<FudBikeLoader> createState() => _FudBikeLoaderState();
}

class _FudBikeLoaderState extends State<FudBikeLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          final bounceY = math.sin(t * math.pi * 4) * 2.2;
          final leanRad = math.sin(t * math.pi * 2) * 0.035;

          return CustomPaint(
            painter: _RoadTrackPainter(
              progress: t,
              trackColor: widget.trackColor,
              accentColor: widget.accentColor,
            ),
            child: Align(
              alignment: const Alignment(0, -0.15),
              child: Transform.translate(
                offset: Offset(0, bounceY),
                child: Transform.rotate(
                  angle: leanRad,
                  child: child,
                ),
              ),
            ),
          );
        },
        child: Icon(
          Icons.two_wheeler,
          size: widget.height * 0.68,
          color: widget.bikeColor,
        ),
      ),
    );
  }
}

class _RoadTrackPainter extends CustomPainter {
  _RoadTrackPainter({
    required this.progress,
    required this.trackColor,
    required this.accentColor,
  });

  final double progress;
  final Color trackColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 6;

    // Subtle solid road baseline
    final basePaint = Paint()
      ..color = trackColor.withValues(alpha: 0.45)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), basePaint);

    // Moving dashed lane markers scrolling right-to-left under the bike
    final dashPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    const dashWidth = 14.0;
    const dashGap = 14.0;
    const period = dashWidth + dashGap;
    final offset = progress * period;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(8, y - 4, size.width - 16, 8));
    for (double x = size.width + period - offset; x > -period; x -= period) {
      canvas.drawLine(Offset(x, y), Offset(x + dashWidth, y), dashPaint);
    }
    canvas.restore();

    // Subtle trailing speed lines behind the bike
    final windPaint = Paint()
      ..color = trackColor.withValues(alpha: 0.7)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final windShift = (progress * 12) % 12;
    final leftX = size.width * 0.16 - windShift * 0.4;
    canvas.drawLine(
      Offset(leftX, size.height * 0.36),
      Offset(leftX + 12, size.height * 0.36),
      windPaint,
    );
    canvas.drawLine(
      Offset(leftX + 4, size.height * 0.52),
      Offset(leftX + 18, size.height * 0.52),
      windPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RoadTrackPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.accentColor != accentColor;
}
