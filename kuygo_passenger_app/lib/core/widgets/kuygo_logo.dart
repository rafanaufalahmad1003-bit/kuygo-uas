import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Premium Rounded Badge Icon ──
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF0A192F),
                Color(0xFF0D2B4E),
                Color(0xFF144272),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0D2137).withValues(alpha: 0.28),
                blurRadius: size * 0.22,
                offset: Offset(0, size * 0.08),
              ),
              BoxShadow(
                color: const Color(0xFF2196F3).withValues(alpha: 0.18),
                blurRadius: size * 0.16,
                offset: Offset(0, size * 0.03),
              ),
            ],
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: size * 0.02,
            ),
          ),
          child: CustomPaint(
            painter: _KuyGoLogoPainter(),
          ),
        ),
        if (showText) ...[
          SizedBox(height: size * 0.16),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'Kuy',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: size * 0.36,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                    letterSpacing: -0.6,
                  ),
                ),
                TextSpan(
                  text: 'Go',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: size * 0.36,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1E88E5),
                    letterSpacing: -0.6,
                  ),
                ),
              ],
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: size * 0.16,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.1,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ],
    );
  }
}

class _KuyGoLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft ambient radial glow behind the monogram
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF38BDF8).withValues(alpha: 0.32),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(w * 0.62, h * 0.36), radius: w * 0.42),
      );
    canvas.drawCircle(Offset(w * 0.62, h * 0.36), w * 0.42, glowPaint);

    // Subtle crisp white left vertical pill of 'K'
    final stemPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white,
          Color(0xFFDBEAFE),
        ],
      ).createShader(Rect.fromLTWH(w * 0.24, h * 0.22, w * 0.15, h * 0.56))
      ..style = PaintingStyle.fill;

    final stemRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.22, w * 0.15, h * 0.56),
      Radius.circular(w * 0.075),
    );
    canvas.drawRRect(stemRRect, stemPaint);

    // Gradient electric blue diagonal arms of 'K'
    final armPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0xFF38BDF8),
          Color(0xFF2196F3),
          Color(0xFF1D4ED8),
        ],
      ).createShader(Rect.fromLTWH(w * 0.36, h * 0.22, w * 0.44, h * 0.56))
      ..style = PaintingStyle.fill;

    // Upper wing pointing toward pin
    final topWing = Path()
      ..moveTo(w * 0.40, h * 0.50)
      ..lineTo(w * 0.66, h * 0.26)
      ..quadraticBezierTo(w * 0.72, h * 0.22, w * 0.75, h * 0.28)
      ..quadraticBezierTo(w * 0.77, h * 0.33, w * 0.72, h * 0.38)
      ..lineTo(w * 0.49, h * 0.56)
      ..close();
    canvas.drawPath(topWing, armPaint);

    // Lower dynamic wing
    final bottomWing = Path()
      ..moveTo(w * 0.44, h * 0.49)
      ..lineTo(w * 0.73, h * 0.71)
      ..quadraticBezierTo(w * 0.77, h * 0.75, w * 0.73, h * 0.79)
      ..quadraticBezierTo(w * 0.68, h * 0.82, w * 0.62, h * 0.77)
      ..lineTo(w * 0.39, h * 0.56)
      ..close();
    canvas.drawPath(bottomWing, armPaint);

    // Crisp glowing location dot at top-right apex
    final pinOuter = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.72, h * 0.26), w * 0.088, pinOuter);

    final pinInner = Paint()
      ..color = const Color(0xFF0EA5E9)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.72, h * 0.26), w * 0.044, pinInner);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
