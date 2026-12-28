import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/ride_booking_store.dart';
import '../../core/widgets/curved_navy_header.dart';
import '../../core/widgets/custom_button.dart';

class _DriverLiveRatingRow extends StatelessWidget {
  final String? driverUid;
  const _DriverLiveRatingRow({required this.driverUid});

  @override
  Widget build(BuildContext context) {
    final fb = FirebaseService.instance;
    if (!fb.isInitialized ||
        fb.firestore == null ||
        driverUid == null ||
        driverUid!.isEmpty) {
      return const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.star_rounded, color: Colors.amber, size: 18),
          SizedBox(width: 4),
          Text(
            'Baru',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          SizedBox(width: 4),
          Text(
            '(belum ada ulasan)',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      );
    }

    return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
      future: fb.firestore!
          .collection('ratings')
          .where('driverUid', isEqualTo: driverUid)
          .get(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? const [];
        if (docs.isEmpty) {
          return const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.star_rounded, color: Colors.amber, size: 18),
              SizedBox(width: 4),
              Text(
                'Baru',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              SizedBox(width: 4),
              Text(
                '(belum ada ulasan)',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          );
        }
        var total = 0.0;
        for (final doc in docs) {
          final r = doc.data()['rating'];
          if (r is num) total += r.toDouble();
        }
        final avg = (total / docs.length).toStringAsFixed(1);
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
            const SizedBox(width: 4),
            Text(
              avg,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(width: 4),
            Text(
              '(${docs.length} ulasan)',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        );
      },
    );
  }
}

class DriverFoundScreen extends StatelessWidget {
  const DriverFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final booking = RideBookingStore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Curved Navy Header (matching Figma Row 3 Screen 5) ──
            const CurvedNavyHeader(
              title: 'Driver Ditemukan',
              showBackButton: true,
              bottomPadding: 36,
            ),

            // ── Driver Info Card with Overlapping Avatar ──
            Transform.translate(
              offset: const Offset(0, -32),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Circular Avatar overlapping card top
                      Transform.translate(
                        offset: const Offset(0, -32),
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primaryBlue,
                            border: Border.all(color: AppColors.white, width: 3),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8),
                            ],
                          ),
                          child: const Icon(Icons.person, color: AppColors.white, size: 44),
                        ),
                      ),

                      Transform.translate(
                        offset: const Offset(0, -16),
                        child: Column(
                          children: [
                            Text(
                              booking.driverName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _DriverLiveRatingRow(driverUid: booking.driverUid),
                            const SizedBox(height: 4),
                            Text(
                              '${booking.vehicleInfo} • ${booking.plateNumber}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.accentBlue),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Call & Chat Action Buttons (matching Figma)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildCircleAction(
                            icon: Icons.phone_rounded,
                            label: 'Panggilan',
                            color: AppColors.primaryDark,
                            onTap: () {
                              _showCallModal(context);
                            },
                          ),
                          const SizedBox(width: 48),
                          _buildCircleAction(
                            icon: Icons.chat_bubble_rounded,
                            label: 'Chat',
                            color: AppColors.primaryDark,
                            onTap: () {
                              final booking = RideBookingStore.instance;
                              final sessionId = booking.firestoreOrderId != null
                                  ? 'order_${booking.firestoreOrderId}'
                                  : null;
                              Navigator.pushNamed(
                                context,
                                AppConstants.chatRoute,
                                arguments: {
                                  'driverName': booking.driverName,
                                  'vehicleInfo': booking.vehicleInfo,
                                  'plateNumber': booking.plateNumber,
                                  'sessionId': sessionId,
                                  'routeLabel': booking.routeLabel,
                                },
                              );
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Rocket Estimated Arrival Card (matching Figma)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4F8),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.grey200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.rocket_launch_rounded, color: AppColors.primaryDark, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Driver tiba dalam 3 menit',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Tujuan: ${RideBookingStore.instance.destinationTitle}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Pantau Perjalanan Button
                      CustomButton(
                        text: 'Pantau Perjalanan',
                        onPressed: () {
                          Navigator.pushNamed(context, AppConstants.rideTrackingRoute);
                        },
                      ),

                      const SizedBox(height: 12),

                      // Red cancel text
                      GestureDetector(
                        onTap: () {
                          final orderId = RideBookingStore.instance.orderId;
                          if (orderId != null) {
                            unawaited(ApiService.instance
                                .updateOrderStatus(orderId, 'cancelled'));
                          }
                          RideBookingStore.instance.clearOrder();
                          Navigator.pop(context);
                        },
                        child: const Text(
                          'Batalkan pesanan',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircleAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  void _showCallModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        width: double.infinity,
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Panggilan Suara', style: TextStyle(color: AppColors.white, fontSize: 16)),
            const SizedBox(height: 24),
            Container(
              width: 90,
              height: 90,
              decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle),
              child: const Icon(Icons.person, color: AppColors.white, size: 54),
            ),
            const SizedBox(height: 16),
            const Text(
              'Ahmad Rizky',
              style: TextStyle(color: AppColors.white, fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text('Menghubungi...', style: TextStyle(color: AppColors.white.withValues(alpha: 0.7), fontSize: 13)),
            const SizedBox(height: 48),
            // End call button (red)
            GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
                child: const Icon(Icons.call_end_rounded, color: AppColors.white, size: 28),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
