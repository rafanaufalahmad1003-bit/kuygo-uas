import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/ride_booking_store.dart';
import '../../core/widgets/custom_button.dart';

class RideCompleteScreen extends StatelessWidget {
  const RideCompleteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final booking = RideBookingStore.instance;
    final isPaid = booking.paymentStatus == 'paid';
    final isCash = booking.paymentStatus == 'pending_cash';
    final hasMethodSelected = isPaid || isCash;
    final badgeBg = isPaid
        ? AppColors.successLight
        : isCash
            ? const Color(0xFFEFF5FF)
            : AppColors.warningLight;
    final badgeFg = isPaid
        ? AppColors.success
        : isCash
            ? AppColors.accentBlue
            : AppColors.warning;
    final badgeText = isPaid
        ? 'Lunas'
        : isCash
            ? 'Bayar Tunai ke Driver'
            : 'Menunggu Pembayaran';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              // ── Success Check Circle ──
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.3), width: 3),
                ),
                child: const Center(
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                    size: 56,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Perjalanan Selesai!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Kamu telah sampai di tujuan dengan selamat.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 24),

              // ── Receipt Card ──
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.grey200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Order ID & Time
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'ID: #${booking.orderCode ?? 'KYG-984712'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badgeText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badgeFg),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 14),

                    // Driver info
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.primaryBlue,
                          child: Icon(Icons.person, color: AppColors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${booking.driverName} (${booking.rideType})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                              ),
                              Text(
                                '${booking.vehicleInfo} • ${booking.plateNumber}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 16),

                    // Route details
                    _buildRouteRow(
                      icon: Icons.my_location_rounded,
                      color: AppColors.success,
                      title: booking.pickupTitle,
                      subtitle: 'Titik Jemput',
                    ),
                    Container(
                      width: 2,
                      height: 20,
                      margin: const EdgeInsets.only(left: 9),
                      color: AppColors.grey300,
                    ),
                    _buildRouteRow(
                      icon: Icons.location_on_rounded,
                      color: AppColors.error,
                      title: booking.destinationTitle,
                      subtitle: 'Tujuan',
                    ),

                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 16),

                    // Payment breakdown
                    _buildPriceRow(
                      'Tarif ${booking.rideType} (${booking.distanceKm.toStringAsFixed(1)} km)',
                      booking.fareText,
                    ),
                    if (booking.selectedPaymentName != null &&
                        booking.selectedPaymentName!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _buildPriceRow(
                        'Metode Pembayaran',
                        booking.selectedPaymentName!,
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Total Pembayaran',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          booking.fareText,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isPaid
                          ? 'Pembayaran sudah lunas. Terima kasih telah menggunakan KuyGo!'
                          : isCash
                              ? 'Silakan lakukan pembayaran tunai langsung ke driver'
                              : 'Silakan pilih metode pembayaran untuk menyelesaikan tagihan',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Action Buttons ──
              CustomButton(
                text: hasMethodSelected
                    ? 'Beri Rating Driver'
                    : 'Pilih Metode Pembayaran',
                icon: hasMethodSelected
                    ? Icons.star_rounded
                    : Icons.payments_rounded,
                onPressed: () {
                  if (hasMethodSelected) {
                    Navigator.pushReplacementNamed(
                      context,
                      AppConstants.ratingRoute,
                    );
                  } else {
                    Navigator.pushNamed(
                      context,
                      AppConstants.paymentMethodsRoute,
                      arguments: {
                        'isCheckout': true,
                        'totalAmount': booking.fareText,
                      },
                    );
                  }
                },
              ),

              if (!isPaid && isCash) ...[
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      AppConstants.paymentMethodsRoute,
                      arguments: {
                        'isCheckout': true,
                        'totalAmount': booking.fareText,
                      },
                    );
                  },
                  child: const Text(
                    'Ganti ke Pembayaran Online',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentBlue,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 12),

              TextButton(
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(context, AppConstants.homeRoute, (route) => false);
                },
                child: const Text(
                  'Kembali ke Beranda',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildRouteRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _buildPriceRow(String label, String value, {bool isDiscount = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: isDiscount ? AppColors.success : AppColors.textSecondary,
              fontWeight: isDiscount ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            color: isDiscount ? AppColors.success : AppColors.textPrimary,
            fontWeight: isDiscount ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
