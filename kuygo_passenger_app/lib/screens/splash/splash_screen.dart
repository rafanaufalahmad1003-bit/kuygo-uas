import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../driver/driver_app.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// SplashScreen dengan Animasi Logo Bertahap (Staged Multi-Step Animation)
/// Menghilangkan masalah "layar putih", menampilkan proses perakitan logo K,
/// pin lokasi, teks brand, dan indikator loading Universitas Malikussaleh.
/// ─────────────────────────────────────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Staged Animations
  late final Animation<double> _bgFade;
  late final Animation<double> _stemHeight;
  late final Animation<double> _armsScale;
  late final Animation<double> _pinDrop;
  late final Animation<double> _textFade;
  late final Animation<double> _subFade;
  late final Animation<double> _progressValue;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    // 0.0 - 0.2: Background and glow
    _bgFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.25, curve: Curves.easeIn),
      ),
    );

    // 0.15 - 0.45: Batang vertikal K tumbuh ke atas
    _stemHeight = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.45, curve: Curves.easeOutBack),
      ),
    );

    // 0.35 - 0.65: Kaki diagonal biru K melesat keluar
    _armsScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    // 0.55 - 0.78: Pin lokasi jatuh memantul di pojok atas K
    _pinDrop = Tween<double>(begin: -50.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 0.78, curve: Curves.bounceOut),
      ),
    );

    // 0.65 - 0.88: Brand text "KuyGo" fade & slide up
    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.65, 0.88, curve: Curves.easeOut),
      ),
    );

    // 0.75 - 1.0: Subtitle & badge kampus UNIMAL
    _subFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.75, 1.0, curve: Curves.easeIn),
      ),
    );

    // 0.2 - 0.95: Progress bar loading
    _progressValue = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.20, 0.95, curve: Curves.easeInOut),
      ),
    );

    _controller.forward();

    // Auto navigate ke Welcome screen setelah animasi selesai
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Navigator.pushReplacementNamed(context, AppConstants.welcomeRoute);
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
    return Scaffold(
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progressPercent = (_progressValue.value * 100).toInt();

          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              // Background bernuansa Dark Navy elegan khas KuyGo, bukan putih polos
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF071426),
                  Color(0xFF0D2137),
                  Color(0xFF132F4C),
                ],
              ),
            ),
            child: SafeArea(
              child: Stack(
                children: [
                  // ── Ambient Glow Background ──
                  Positioned(
                    top: -60,
                    right: -60,
                    child: Opacity(
                      opacity: _bgFade.value * 0.15,
                      child: Container(
                        width: 260,
                        height: 260,
                        decoration: const BoxDecoration(
                          color: AppColors.accentBlue,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),

                  // ── Center Content: Animated Staged Logo ──
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Secret double-tap switch to Driver
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onDoubleTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const KuyGoDriverApp(),
                              ),
                            );
                          },
                          child: SizedBox(
                            width: 140,
                            height: 140,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Step 1 & 2: Custom Painter for Staged 'K'
                                CustomPaint(
                                  size: const Size(120, 120),
                                  painter: _StagedLogoPainter(
                                    stemProgress: _stemHeight.value,
                                    armsProgress: _armsScale.value,
                                  ),
                                ),

                                // Step 3: Bouncing Location Pin
                                if (_armsScale.value > 0.4)
                                  Positioned(
                                    top: 14 + _pinDrop.value,
                                    right: 18,
                                    child: Transform.scale(
                                      scale: (_controller.value > 0.55) ? 1.0 : 0.0,
                                      child: Container(
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          color: AppColors.accentBlue,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.accentBlue.withValues(alpha: 0.6),
                                              blurRadius: 10,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 2.5,
                                          ),
                                        ),
                                        child: const Center(
                                          child: Icon(
                                            Icons.location_on,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Step 4: Staged Brand Text "KuyGo"
                        Opacity(
                          opacity: _textFade.value,
                          child: Transform.translate(
                            offset: Offset(0, 20 * (1.0 - _textFade.value)),
                            child: RichText(
                              text: const TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Kuy',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 38,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'Go',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 38,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.accentBlue,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Step 5: Campus Subtitle & Tagline
                        Opacity(
                          opacity: _subFade.value,
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.school_rounded,
                                      color: AppColors.accentBlue,
                                      size: 14,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Universitas Malikussaleh • Lhokseumawe',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Perjalanan Nyaman, Harga Terjangkau',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Bottom Section: Interactive Progress Indicator ──
                  Positioned(
                    bottom: 36,
                    left: 48,
                    right: 48,
                    child: Column(
                      children: [
                        // Progress bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            height: 5,
                            color: Colors.white.withValues(alpha: 0.15),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: _progressValue.value,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        AppColors.accentBlue,
                                        Color(0xFF64B5F6),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.accentBlue.withValues(alpha: 0.8),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Menyiapkan rute kampus...',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                            Text(
                              '$progressPercent%',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentBlue,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Staged Logo Painter: Menggambar huruf K secara bertahap
/// ─────────────────────────────────────────────────────────────────────────────
class _StagedLogoPainter extends CustomPainter {
  final double stemProgress;
  final double armsProgress;

  _StagedLogoPainter({
    required this.stemProgress,
    required this.armsProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Outer glow backing
    final glowPaint = Paint()
      ..color = const Color(0xFF2196F3).withValues(alpha: 0.25 * stemProgress)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    canvas.drawCircle(Offset(w / 2, h / 2), (w * 0.45) * stemProgress, glowPaint);

    // Batang Vertikal K (Dark Navy/Slate Blue dengan Border Putih)
    if (stemProgress > 0.0) {
      final currentStemHeight = (h * 0.65) * stemProgress;
      final stemPaint = Paint()
        ..color = const Color(0xFF1B3A5C)
        ..style = PaintingStyle.fill;

      final stemRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          w * 0.20,
          h * 0.85 - currentStemHeight,
          w * 0.22,
          currentStemHeight,
        ),
        Radius.circular(w * 0.11),
      );
      canvas.drawRRect(stemRRect, stemPaint);

      // Border outline
      final borderPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawRRect(stemRRect, borderPaint);
    }

    // Kaki Diagonal Biru K (Tumbuh ke kanan-atas dan kanan-bawah)
    if (armsProgress > 0.0) {
      final bluePaint = Paint()
        ..color = const Color(0xFF2196F3)
        ..style = PaintingStyle.fill;

      // Top Arm
      final topArmPath = Path();
      final targetX1 = w * 0.38 + (w * 0.28 * armsProgress);
      final targetY1 = h * 0.52 - (h * 0.26 * armsProgress);

      topArmPath.moveTo(w * 0.38, h * 0.52);
      topArmPath.lineTo(targetX1, targetY1);
      topArmPath.lineTo(targetX1 + (w * 0.12 * armsProgress), targetY1 + (h * 0.08 * armsProgress));
      topArmPath.lineTo(w * 0.44, h * 0.62);
      topArmPath.close();
      canvas.drawPath(topArmPath, bluePaint);

      // Bottom Arm
      final bottomArmPath = Path();
      final targetX2 = w * 0.38 + (w * 0.30 * armsProgress);
      final targetY2 = h * 0.55 + (h * 0.28 * armsProgress);

      bottomArmPath.moveTo(w * 0.38, h * 0.55);
      bottomArmPath.lineTo(targetX2, targetY2);
      bottomArmPath.lineTo(targetX2 + (w * 0.12 * armsProgress), targetY2 - (h * 0.08 * armsProgress));
      bottomArmPath.lineTo(w * 0.46, h * 0.48);
      bottomArmPath.close();
      canvas.drawPath(bottomArmPath, bluePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StagedLogoPainter oldDelegate) {
    return oldDelegate.stemProgress != stemProgress ||
        oldDelegate.armsProgress != armsProgress;
  }
}
