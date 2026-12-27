import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/firebase_service.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// SplashScreen sesuai screenshot Figma KuyGo:
///   1. Logo K + pin lokasi biru muncul dahulu di atas background putih bersih.
///   2. Gelombang biru S-wave + siluet gedung kota naik dari bawah.
///   3. Teks "KuyGo" dengan "Passenger" rata kanan di bawah "Go" swipe-in.
///   4. Kurir/motor melaju melewati skyline di atas garis progress biru gelap.
/// ─────────────────────────────────────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _waveSlide;
  late final Animation<double> _titleFade;
  late final Animation<double> _titleSlide;
  late final Animation<double> _roleFade;
  late final Animation<double> _roleSlide;
  late final Animation<double> _scooterProgress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    _logoScale = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.30, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.22, curve: Curves.easeOut),
      ),
    );

    _waveSlide = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.20, 0.56, curve: Curves.easeOutCubic),
      ),
    );

    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.32, 0.60, curve: Curves.easeOut),
      ),
    );
    _titleSlide = Tween<double>(begin: 28.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.32, 0.64, curve: Curves.easeOutCubic),
      ),
    );

    _roleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.46, 0.74, curve: Curves.easeOut),
      ),
    );
    _roleSlide = Tween<double>(begin: 24.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.46, 0.78, curve: Curves.easeOutCubic),
      ),
    );

    _scooterProgress = Tween<double>(begin: -0.25, end: 0.52).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.30, 0.96, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        final nextRoute = FirebaseService.instance.currentUser != null
            ? AppConstants.homeRoute
            : AppConstants.welcomeRoute;
        Navigator.pushReplacementNamed(context, nextRoute);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final waveHeight = screen.height * 0.45;

    return Scaffold(
      backgroundColor: Colors.white,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Stack(
            children: [
              // ── Bottom Blue S-Wave + City Skyline + Animated Rider ──
              Positioned(
                left: 0,
                right: 0,
                bottom: -waveHeight * _waveSlide.value,
                height: waveHeight,
                child: _FigmaCityScene(
                  scooterProgress: _scooterProgress.value,
                  lineProgress: _controller.value.clamp(0.0, 1.0),
                ),
              ),

              // ── Top Centered Logo & Stacked Wordmark ──
              Positioned(
                left: 0,
                right: 0,
                top: screen.height * 0.16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Vector K + Floating Pin
                    Opacity(
                      opacity: _logoFade.value,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: const SizedBox(
                          width: 132,
                          height: 146,
                          child: CustomPaint(
                            painter: _FigmaKPinLogoPainter(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // "KuyGo" + "Passenger" aligned under "Go"
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Opacity(
                          opacity: _titleFade.value,
                          child: Transform.translate(
                            offset: Offset(_titleSlide.value, 0),
                            child: RichText(
                              text: const TextSpan(
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  height: 1.0,
                                  letterSpacing: -0.6,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Kuy',
                                    style: TextStyle(color: Color(0xFF03244D)),
                                  ),
                                  TextSpan(
                                    text: 'Go',
                                    style: TextStyle(color: Color(0xFF0B5BFF)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Opacity(
                          opacity: _roleFade.value,
                          child: Transform.translate(
                            offset: Offset(-_roleSlide.value, 0),
                            child: const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Text(
                                'Passenger',
                                style: TextStyle(
                                  color: Color(0xFF0B3D78),
                                  fontSize: 20,
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FigmaKPinLogoPainter extends CustomPainter {
  const _FigmaKPinLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final navyGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF032046), Color(0xFF083978)],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final blueGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF0B4696), Color(0xFF0B5BFF)],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    // Left rounded vertical stem of K
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.30, w * 0.19, h * 0.56),
        Radius.circular(w * 0.095),
      ),
      Paint()..shader = navyGradient,
    );

    // Lower diagonal leg (bright blue)
    final lowerLeg = Path()
      ..moveTo(w * 0.38, h * 0.55)
      ..lineTo(w * 0.54, h * 0.45)
      ..lineTo(w * 0.80, h * 0.77)
      ..quadraticBezierTo(w * 0.84, h * 0.84, w * 0.76, h * 0.88)
      ..quadraticBezierTo(w * 0.68, h * 0.91, w * 0.61, h * 0.83)
      ..close();
    canvas.drawPath(lowerLeg, Paint()..shader = blueGradient);

    // Upper diagonal slash (navy -> blue with crisp white cut gap)
    final upperLeg = Path()
      ..moveTo(w * 0.16, h * 0.78)
      ..lineTo(w * 0.60, h * 0.36)
      ..quadraticBezierTo(w * 0.67, h * 0.30, w * 0.77, h * 0.30)
      ..lineTo(w * 0.82, h * 0.30)
      ..lineTo(w * 0.33, h * 0.80)
      ..quadraticBezierTo(w * 0.24, h * 0.88, w * 0.16, h * 0.78)
      ..close();
    canvas.drawPath(upperLeg, Paint()..shader = navyGradient);

    // Floating blue location pin above top-right arm
    final pinCx = w * 0.66;
    final pinTop = h * 0.04;
    final pinPath = Path()
      ..moveTo(pinCx, h * 0.31)
      ..cubicTo(
        pinCx - w * 0.20,
        h * 0.19,
        pinCx - w * 0.19,
        pinTop,
        pinCx,
        pinTop,
      )
      ..cubicTo(
        pinCx + w * 0.19,
        pinTop,
        pinCx + w * 0.20,
        h * 0.19,
        pinCx,
        h * 0.31,
      )
      ..close();
    canvas.drawPath(
      pinPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1D74FF), Color(0xFF0A4396)],
        ).createShader(Rect.fromLTWH(pinCx - 26, pinTop, 52, 42)),
    );
    canvas.drawCircle(
      Offset(pinCx, h * 0.145),
      w * 0.064,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FigmaCityScene extends StatelessWidget {
  final double scooterProgress;
  final double lineProgress;

  const _FigmaCityScene({
    required this.scooterProgress,
    required this.lineProgress,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Double-curve S-wave + layered skyline silhouette
            Positioned.fill(
              child: CustomPaint(
                painter: _CityWaveAndSkylinePainter(),
              ),
            ),

            // Animated horizontal road line with circular dot
            Positioned(
              left: 0,
              bottom: h * 0.24,
              width: w * (0.28 + 0.50 * lineProgress),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 4,
                      color: const Color(0xFF042557),
                    ),
                  ),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: Color(0xFF042557),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),

            // Animated Scooter Rider silhouette with speed lines
            Positioned(
              left: (w * scooterProgress) - 52,
              bottom: h * 0.29,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _speedLine(22),
                      const SizedBox(height: 5),
                      _speedLine(30),
                      const SizedBox(height: 5),
                      _speedLine(18),
                    ],
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.delivery_dining_rounded,
                    size: 92,
                    color: const Color(0xFF1F2937),
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.32),
                        blurRadius: 10,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _speedLine(double width) => Container(
        width: width,
        height: 2.2,
        decoration: BoxDecoration(
          color: const Color(0xFF0B2545).withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(2),
        ),
      );
}

class _CityWaveAndSkylinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Deep royal blue S-wave background
    final wavePath = Path()
      ..moveTo(0, h * 0.14)
      ..cubicTo(w * 0.22, -h * 0.04, w * 0.42, h * 0.28, w * 0.68, h * 0.16)
      ..cubicTo(w * 0.85, h * 0.08, w * 0.94, h * 0.05, w, h * 0.11)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      wavePath,
      Paint()..color = const Color(0xFF063F8C),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.14)
        ..cubicTo(w * 0.22, -h * 0.04, w * 0.42, h * 0.28, w * 0.68, h * 0.16)
        ..cubicTo(w * 0.85, h * 0.08, w * 0.94, h * 0.05, w, h * 0.11),
      Paint()
        ..color = const Color(0xFF031D40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // 2. Layered light-blue city skyline buildings
    final baseY = h * 0.62;
    final backSkyline = Paint()..color = const Color(0xFF91C2F2).withValues(alpha: 0.70);
    final frontSkyline = Paint()..color = const Color(0xFF5C9EE5).withValues(alpha: 0.88);

    const backHeights = [
      0.16, 0.22, 0.14, 0.26, 0.19, 0.28, 0.17, 0.24, 0.15, 0.27, 0.20, 0.18,
    ];
    final bw = w / backHeights.length;
    for (var i = 0; i < backHeights.length; i++) {
      final bh = h * backHeights[i];
      canvas.drawRect(
        Rect.fromLTWH(i * bw, baseY - bh, bw + 1, bh),
        backSkyline,
      );
    }

    const frontHeights = [
      0.12, 0.20, 0.15, 0.23, 0.11, 0.19, 0.25, 0.14, 0.21, 0.16, 0.22, 0.13,
      0.18, 0.12,
    ];
    final fw = w / frontHeights.length;
    for (var i = 0; i < frontHeights.length; i++) {
      final fh = h * frontHeights[i];
      canvas.drawRect(
        Rect.fromLTWH(i * fw + 2, baseY - fh, fw - 2, fh),
        frontSkyline,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
