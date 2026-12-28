import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/ride_booking_store.dart';

class SearchingDriverScreen extends StatefulWidget {
  const SearchingDriverScreen({super.key});

  @override
  State<SearchingDriverScreen> createState() => _SearchingDriverScreenState();
}

class _SearchingDriverScreenState extends State<SearchingDriverScreen> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulse1;
  late Animation<double> _pulse2;
  late Animation<double> _pulse3;
  Timer? _timer;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _orderSub;
  bool _navigated = false;
  bool _showDemoFallback = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _pulse1 = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: const Interval(0.0, 0.7, curve: Curves.easeOut)),
    );
    _pulse2 = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: const Interval(0.2, 0.9, curve: Curves.easeOut)),
    );
    _pulse3 = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: const Interval(0.4, 1.0, curve: Curves.easeOut)),
    );

    final docId = RideBookingStore.instance.firestoreOrderId;
    final stream = docId != null
        ? FirebaseService.instance.watchOrder(docId)
        : null;

    if (stream != null) {
      // Dengarkan konfirmasi Driver secara real-time dari Firestore.
      _orderSub = stream.listen((snap) {
        final data = snap.data();
        if (data == null || _navigated) return;
        final status = (data['status'] ?? '').toString();
        if (status == 'accepted' || status == 'on_trip') {
          RideBookingStore.instance.setAssignedDriver(
            uid: data['driverUid']?.toString(),
            name: data['driverName']?.toString(),
            phone: data['driverPhone']?.toString(),
            vehicle: data['vehicleInfo']?.toString(),
            plate: data['plateNumber']?.toString(),
          );
          _onDriverFound();
        }
      });
      // Tampilkan tombol simulasi cepat setelah 6 detik jika demo memakai 1 HP.
      _timer = Timer(const Duration(seconds: 6), () {
        if (mounted && !_navigated) {
          setState(() => _showDemoFallback = true);
        }
      });
    } else {
      // Fallback offline: otomatis lanjut setelah 4 detik.
      _timer = Timer(const Duration(seconds: 4), _onDriverFound);
    }
  }

  void _onDriverFound() {
    if (_navigated) return;
    _navigated = true;
    _orderSub?.cancel();
    _timer?.cancel();
    final booking = RideBookingStore.instance;
    final orderId = booking.orderId;
    if (orderId != null) {
      unawaited(ApiService.instance.acceptOrderWithDriver(
        orderId: orderId,
        plateNumber: booking.plateNumber,
      ));
    }
    if (mounted) {
      Navigator.pushReplacementNamed(context, AppConstants.driverFoundRoute);
    }
  }

  void _cancelOrder() {
    final booking = RideBookingStore.instance;
    final orderId = booking.orderId;
    if (orderId != null) {
      unawaited(ApiService.instance.updateOrderStatus(orderId, 'cancelled'));
    }
    final docId = booking.firestoreOrderId;
    if (docId != null) {
      unawaited(FirebaseService.instance.updateOrderStatus(docId, 'cancelled'));
    }
    booking.clearOrder();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _timer?.cancel();
    _orderSub?.cancel();
    super.dispose();
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Red exclamation icon
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(Icons.error_outline_rounded, color: AppColors.error, size: 36),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Batalkan Pesanan?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Apakah Anda yakin ingin membatalkan pesanan ini? Driver mungkin sudah dekat.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            // Ya, Batalkan Button
            ElevatedButton(
              onPressed: () {
                _timer?.cancel();
                _cancelOrder();
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Ya, Batalkan', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.white)),
            ),
            const SizedBox(height: 8),
            // Tidak Button
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tidak', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A192F),
      body: SafeArea(
        child: Column(
          children: [
            // Top close button
            Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.white, size: 24),
                  onPressed: _showCancelDialog,
                ),
              ),
            ),

            const Spacer(),

            // ── Radar Pulse Animation (matching Figma Row 3 Screen 3) ──
            Center(
              child: SizedBox(
                width: 240,
                height: 240,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _pulse3,
                      builder: (context, child) => Container(
                        width: 240 * _pulse3.value,
                        height: 240 * _pulse3.value,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.accentBlue.withValues(alpha: (1.0 - _pulse3.value) * 0.2),
                        ),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _pulse2,
                      builder: (context, child) => Container(
                        width: 180 * _pulse2.value,
                        height: 180 * _pulse2.value,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.accentBlue.withValues(alpha: (1.0 - _pulse2.value) * 0.3),
                        ),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _pulse1,
                      builder: (context, child) => Container(
                        width: 120 * _pulse1.value,
                        height: 120 * _pulse1.value,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.accentBlue.withValues(alpha: (1.0 - _pulse1.value) * 0.4),
                        ),
                      ),
                    ),
                    // Center Passenger Pin
                    Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(
                        color: AppColors.accentBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.location_on_rounded, color: AppColors.white, size: 30),
                    ),
                    // Moving motorcycle dot on radar ring
                    Positioned(
                      top: 40,
                      right: 40,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.two_wheeler_rounded, color: AppColors.primaryDark, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Mencari Driver Terdekat...',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),

            const Spacer(),

            // ── Route & Fare Bottom Card (matching Figma) ──
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.my_location_rounded, color: AppColors.success, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          RideBookingStore.instance.pickupTitle,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        RideBookingStore.instance.fareText,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primaryDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded, color: AppColors.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          RideBookingStore.instance.destinationTitle,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (_showDemoFallback) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _onDriverFound,
                        child: const Text('Lanjutkan Simulasi (1 HP)'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // Batalkan Pesanan Red Text
                  GestureDetector(
                    onTap: _showCancelDialog,
                    child: const Text(
                      'Batalkan Pesanan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
