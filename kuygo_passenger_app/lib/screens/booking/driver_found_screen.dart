import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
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

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: fb.firestore!
          .collection('ratings')
          .where('driverUid', isEqualTo: driverUid)
          .snapshots(),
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

                      const SizedBox(height: 14),

                      // Ringkasan Tarif & Status Pembayaran
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.grey200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Total Tarif Perjalanan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    booking.fareText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: booking.paymentStatus == 'paid'
                                    ? AppColors.successLight
                                    : booking.paymentStatus == 'pending_cash'
                                        ? const Color(0xFFEFF5FF)
                                        : AppColors.warningLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                booking.paymentStatus == 'paid'
                                    ? 'Lunas (${booking.selectedPaymentName ?? 'Online'})'
                                    : booking.paymentStatus == 'pending_cash'
                                        ? 'Tunai Dipilih'
                                        : 'Pilih Pembayaran',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: booking.paymentStatus == 'paid'
                                      ? AppColors.success
                                      : booking.paymentStatus == 'pending_cash'
                                          ? AppColors.accentBlue
                                          : AppColors.warning,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Pilih Metode Pembayaran dulu setelah dapat driver, baru Pantau Perjalanan
                      CustomButton(
                        text: booking.paymentStatus == 'unpaid'
                            ? 'Pilih Metode Pembayaran'
                            : 'Pantau Perjalanan',
                        icon: booking.paymentStatus == 'unpaid'
                            ? Icons.payments_rounded
                            : Icons.navigation_rounded,
                        onPressed: () {
                          if (booking.paymentStatus == 'unpaid') {
                            Navigator.pushNamed(
                              context,
                              AppConstants.paymentMethodsRoute,
                              arguments: {
                                'isCheckout': true,
                                'totalAmount': booking.fareText,
                                'nextRoute': AppConstants.rideTrackingRoute,
                              },
                            );
                          } else {
                            Navigator.pushNamed(context, AppConstants.rideTrackingRoute);
                          }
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
                          final docId = RideBookingStore.instance.firestoreOrderId;
                          if (docId != null && docId.isNotEmpty) {
                            unawaited(FirebaseService.instance
                                .updateOrderStatus(docId, 'cancelled'));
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

  String _toWaNumber(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0')) return '62${digits.substring(1)}';
    if (digits.startsWith('62')) return digits;
    return digits;
  }

  Future<void> _launchPhone(BuildContext context, String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: cleaned);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka aplikasi Telepon.')),
      );
    }
  }

  Future<void> _launchWhatsApp(BuildContext context, String phone) async {
    final wa = _toWaNumber(phone);
    final uri = Uri.parse('https://wa.me/$wa');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka WhatsApp.')),
      );
    }
  }

  void _showCallModal(BuildContext context) {
    final booking = RideBookingStore.instance;
    final phone = booking.driverPhone;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Hubungi Driver',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${booking.driverName} • $phone',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE3F2FD),
                child: Icon(Icons.phone_rounded, color: AppColors.primaryDark),
              ),
              title: const Text('Telepon Biasa', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Buka aplikasi Telepon HP'),
              onTap: () {
                Navigator.pop(ctx);
                _launchPhone(context, phone);
              },
            ),
            const Divider(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE8F5E9),
                child: Icon(Icons.chat_rounded, color: Color(0xFF16A34A)),
              ),
              title: const Text('Hubungi via WhatsApp', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Chat atau telepon suara lewat WhatsApp'),
              onTap: () {
                Navigator.pop(ctx);
                _launchWhatsApp(context, phone);
              },
            ),
            const Divider(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFF3F4F6),
                child: Icon(Icons.copy_rounded, color: AppColors.textPrimary),
              ),
              title: const Text('Salin Nomor HP', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(phone),
              onTap: () {
                Clipboard.setData(ClipboardData(text: phone));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Nomor driver disalin: $phone')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
