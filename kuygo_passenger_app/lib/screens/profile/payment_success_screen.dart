import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/payment_store.dart';

class PaymentSuccessScreen extends StatelessWidget {
  final String totalAmount;
  final String? methodName;
  final String? nextRoute;

  const PaymentSuccessScreen({
    super.key,
    this.totalAmount = 'Rp 12.000',
    this.methodName,
    this.nextRoute,
  });

  static const Color _navy = Color(0xFF0B2D5B);
  static const Color _bg = Color(0xFFF7F9FC);
  static const Color _circleBg = Color(0xFFDDE3ED);
  static const Color _muted = Color(0xFF7B8494);

  @override
  Widget build(BuildContext context) {
    final activeMethod =
        methodName ?? PaymentStore.instance.selectedMethod.name;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Stack(
          children: [
            // Soft decorative circle behind badge
            Positioned(
              top: 24,
              left: -28,
              right: -28,
              child: Center(
                child: Opacity(
                  opacity: 0.70,
                  child: Container(
                    width: 420,
                    height: 420,
                    decoration: const ShapeDecoration(
                      color: _circleBg,
                      shape: OvalBorder(),
                    ),
                  ),
                ),
              ),
            ),

            Column(
              children: [
                const SizedBox(height: 52),

                // Double layered navy check circle
                SizedBox(
                  width: 150,
                  height: 150,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Opacity(
                        opacity: 0.70,
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: const ShapeDecoration(
                            color: _navy,
                            shape: OvalBorder(),
                          ),
                        ),
                      ),
                      Container(
                        width: 100,
                        height: 100,
                        decoration: const ShapeDecoration(
                          color: _navy,
                          shape: OvalBorder(),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 46,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Pembayaran berhasil',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _navy,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  nextRoute == AppConstants.rideTrackingRoute
                      ? 'Pembayaran diterima! Driver siap menjemputmu.'
                      : 'Pembayaran kamu berhasil diproses',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),

                const SizedBox(height: 28),

                // Total bayar card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                    decoration: ShapeDecoration(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        side: const BorderSide(
                          width: 1,
                          color: _circleBg,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Total bayar',
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                totalAmount,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _navy,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _navy.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              activeMethod,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _navy,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // Bottom CTA: Pantau Perjalanan (jika bayar sebelum jalan) atau Beri rating
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushReplacementNamed(
                          context,
                          nextRoute ?? AppConstants.ratingRoute,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _navy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        nextRoute == AppConstants.rideTrackingRoute
                            ? 'Pantau Perjalanan'
                            : 'Beri rating',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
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
    );
  }
}
