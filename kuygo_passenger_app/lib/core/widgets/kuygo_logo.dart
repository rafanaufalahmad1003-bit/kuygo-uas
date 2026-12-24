import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../../driver/driver_app.dart';

class KuyGoLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final String? subtitle;

  const KuyGoLogo({
    super.key,
    this.size = 72,
    this.showText = true,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const KuyGoDriverApp()),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
        // ── Brand Mark Icon ──
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _KuyGoLogoPainter(),
          ),
        ),
        if (showText) ...[
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'Kuy',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: size * 0.38,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                    letterSpacing: -0.5,
                  ),
                ),
                TextSpan(
                  text: 'Go',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: size * 0.38,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentBlue,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: size * 0.16,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
        ],
      ),
    );
  }
}

class _KuyGoLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Paint for Dark Navy vertical leg of 'K'
    final navyPaint = Paint()
      ..color = const Color(0xFF0D2137)
      ..style = PaintingStyle.fill;

    // Paint for Bright Blue arms of 'K'
    final bluePaint = Paint()
      ..color = const Color(0xFF2196F3)
      ..style = PaintingStyle.fill;

    // Left vertical bar of 'K' (rounded pill)
    final verticalRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.18, h * 0.22, w * 0.22, h * 0.65),
      Radius.circular(w * 0.11),
    );
    canvas.drawRRect(verticalRRect, navyPaint);

    // Top diagonal arm with pin
    final topPath = Path()
      ..moveTo(w * 0.38, h * 0.52)
      ..lineTo(w * 0.65, h * 0.28)
      ..arcToPoint(
        Offset(w * 0.76, h * 0.36),
        radius: Radius.circular(w * 0.08),
      )
      ..lineTo(w * 0.44, h * 0.62)
      ..close();
    canvas.drawPath(topPath, bluePaint);

    // Pin circle on the top right
    final pinPaint = Paint()
      ..color = const Color(0xFF2196F3)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.72, h * 0.20), w * 0.12, pinPaint);

    // Pin white inner dot
    final whiteDotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.72, h * 0.20), w * 0.045, whiteDotPaint);

    // Bottom diagonal arm
    final bottomPath = Path()
      ..moveTo(w * 0.38, h * 0.55)
      ..lineTo(w * 0.68, h * 0.82)
      ..arcToPoint(
        Offset(w * 0.78, h * 0.72),
        radius: Radius.circular(w * 0.08),
      )
      ..lineTo(w * 0.46, h * 0.48)
      ..close();
    canvas.drawPath(bottomPath, bluePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}