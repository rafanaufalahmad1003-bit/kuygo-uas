import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/osrm_route_service.dart';
import '../../core/services/ride_booking_store.dart';
import '../../core/widgets/custom_button.dart';

class RideTrackingScreen extends StatefulWidget {
  const RideTrackingScreen({super.key});

  @override
  State<RideTrackingScreen> createState() => _RideTrackingScreenState();
}

class _RideTrackingScreenState extends State<RideTrackingScreen> {
  int _currentStep = 0; // 0: Dijemput (accepted), 1: Perjalanan (on_trip), 2: Sampai (arrived/completed)
  List<LatLng> _routePoints = const [];
  LatLng? _liveDriverPoint;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _orderSub;
  bool _completedNavigated = false;

  @override
  void initState() {
    super.initState();
    final booking = RideBookingStore.instance;
    _routePoints = [booking.pickupCoords, booking.destinationCoords];
    unawaited(_loadOsrmRoute(booking.pickupCoords, booking.destinationCoords));

    final docId = booking.firestoreOrderId;
    final stream = docId != null
        ? FirebaseService.instance.watchOrder(docId)
        : null;
    if (stream != null) {
      _orderSub = stream.listen((snap) {
        final data = snap.data();
        if (data == null || !mounted) return;
        final lat = data['driverLat'];
        final lng = data['driverLng'];
        if (lat is num && lng is num) {
          setState(() {
            _liveDriverPoint = LatLng(lat.toDouble(), lng.toDouble());
          });
        }
        final status = (data['status'] ?? '').toString();
        if (status == 'accepted' && _currentStep != 0) {
          setState(() => _currentStep = 0);
        } else if (status == 'on_trip' && _currentStep != 1) {
          setState(() => _currentStep = 1);
        } else if (status == 'arrived' && _currentStep != 2) {
          setState(() => _currentStep = 2);
        } else if (status == 'cancelled' && !_completedNavigated) {
          _completedNavigated = true;
          final orderId = booking.orderId;
          if (orderId != null) {
            unawaited(ApiService.instance.updateOrderStatus(orderId, 'cancelled'));
          }
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pesanan telah dibatalkan.'),
              backgroundColor: AppColors.error,
            ),
          );
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppConstants.homeRoute,
            (route) => false,
          );
        } else if (status == 'completed' && !_completedNavigated) {
          _completedNavigated = true;
          setState(() => _currentStep = 2);
          final orderId = booking.orderId;
          if (orderId != null) {
            unawaited(ApiService.instance.updateOrderStatus(orderId, 'completed'));
          }
          Navigator.pushReplacementNamed(
            context,
            AppConstants.rideCompleteRoute,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _orderSub?.cancel();
    super.dispose();
  }

  Future<void> _loadOsrmRoute(LatLng pickup, LatLng dest) async {
    final route = await OsrmRouteService.fetchRoute(
      origin: pickup,
      destination: dest,
    );
    if (!mounted || route == null) return;
    setState(() => _routePoints = route.points);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── Simulated Live Map ──
          Positioned.fill(
            child: _buildTrackingMap(),
          ),

          // ── Top Navigation / ETA Card ──
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.navigation_rounded,
                      color: AppColors.accentBlue,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _currentStep == 0
                              ? 'Driver Menuju Jemput'
                              : _currentStep == 1
                                  ? 'Dalam Perjalanan'
                                  : 'Sampai di Tujuan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                      ],
                    ),
                  ),
                  // SOS Button
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.shield_rounded, color: AppColors.white, size: 20),
                      onPressed: () {
                        _showSosDialog(context);
                      },
                      tooltip: 'Bantuan Darurat SOS',
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom Sheet with Ride Details ──
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadowMedium,
                    blurRadius: 24,
                    offset: Offset(0, -6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppColors.grey300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  // Progress Steps
                  Row(
                    children: [
                      _buildStep(0, 'Dijemput'),
                      _buildStepLine(0),
                      _buildStep(1, 'Perjalanan'),
                      _buildStepLine(1),
                      _buildStep(2, 'Sampai'),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Driver Details Mini Bar
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryBlue,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.person_rounded, color: AppColors.white, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              RideBookingStore.instance.driverName,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${RideBookingStore.instance.vehicleInfo} • ${RideBookingStore.instance.plateNumber}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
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
                        tooltip: 'Chat Driver',
                        icon: const Icon(Icons.chat_bubble_rounded, color: AppColors.accentBlue),
                      ),
                      IconButton(
                        onPressed: () {
                          _showCallModal(context);
                        },
                        tooltip: 'Panggil Driver',
                        icon: const Icon(Icons.phone_rounded, color: AppColors.primaryDark),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  // Destination address info
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded, color: AppColors.error, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          RideBookingStore.instance.destinationTitle,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: RideBookingStore.instance.paymentStatus == 'paid'
                              ? AppColors.successLight
                              : const Color(0xFFFFF4E5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          RideBookingStore.instance.paymentStatus == 'paid'
                              ? 'Lunas • ${RideBookingStore.instance.selectedPaymentName ?? 'Online'}'
                              : RideBookingStore.instance.paymentStatus == 'pending_cash'
                                  ? 'Tunai (${RideBookingStore.instance.fareText})'
                                  : RideBookingStore.instance.fareText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: RideBookingStore.instance.paymentStatus == 'paid'
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Complete trip button
                  CustomButton(
                    text: 'Selesaikan Perjalanan',
                    onPressed: () {
                      final booking = RideBookingStore.instance;
                      final orderId = booking.orderId;
                      if (orderId != null) {
                        unawaited(ApiService.instance
                            .updateOrderStatus(orderId, 'completed'));
                      }
                      final docId = booking.firestoreOrderId;
                      if (docId != null) {
                        unawaited(FirebaseService.instance
                            .updateOrderStatus(docId, 'completed'));
                      }
                      _completedNavigated = true;
                      Navigator.pushReplacementNamed(
                          context, AppConstants.rideCompleteRoute);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(int stepIndex, String label) {
    final bool isPassed = _currentStep >= stepIndex;
    final bool isCurrent = _currentStep == stepIndex;

    return Column(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isPassed ? AppColors.primaryDark : AppColors.grey200,
            shape: BoxShape.circle,
            border: isCurrent ? Border.all(color: AppColors.accentBlue, width: 3) : null,
          ),
          child: Center(
            child: isPassed && !isCurrent
                ? const Icon(Icons.check, size: 14, color: AppColors.white)
                : Text(
                    '${stepIndex + 1}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isPassed ? AppColors.white : AppColors.grey600,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isPassed ? FontWeight.w600 : FontWeight.w400,
            color: isPassed ? AppColors.textPrimary : AppColors.grey400,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine(int leftStep) {
    final bool isPassed = _currentStep > leftStep;
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 16, left: 4, right: 4),
        color: isPassed ? AppColors.primaryDark : AppColors.grey200,
      ),
    );
  }

  Widget _buildTrackingMap() {
    final booking = RideBookingStore.instance;
    final pickup = booking.pickupCoords;
    final dest = booking.destinationCoords;
    final activePoints =
        _routePoints.length >= 2 ? _routePoints : [pickup, dest];
    final driverPoint = _liveDriverPoint ??
        (activePoints.length > 2
            ? activePoints[activePoints.length ~/ 2]
            : LatLng(
                (pickup.latitude + dest.latitude) / 2,
                (pickup.longitude + dest.longitude) / 2,
              ));

    return Stack(
      children: [
        // Live OpenStreetMap centered on selected route
        FlutterMap(
          options: MapOptions(
            initialCenter: driverPoint,
            initialZoom: 14.2,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.kuygo.kuygo_passenger',
            ),
            PolylineLayer(
              polylines: [
                Polyline(
                  points: activePoints,
                  strokeWidth: 5.0,
                  color: AppColors.accentBlue,
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                // Pickup
                Marker(
                  point: pickup,
                  width: 42,
                  height: 42,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 6),
                      ],
                    ),
                    child: const Icon(Icons.person_pin_circle_rounded, color: Colors.white, size: 24),
                  ),
                ),
                // Live Moving Driver on Route
                Marker(
                  point: driverPoint,
                  width: 48,
                  height: 48,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.accentBlue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accentBlue.withValues(alpha: 0.6),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.two_wheeler_rounded, color: Colors.white, size: 26),
                  ),
                ),
                // Destination
                Marker(
                  point: dest,
                  width: 42,
                  height: 42,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 6),
                      ],
                    ),
                    child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 24),
                  ),
                ),
              ],
            ),
          ],
        ),

        // Live status pill floating over map
        Positioned(
          top: MediaQuery.of(context).padding.top + 90,
          left: 16,
          right: 16,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 8),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.radar_rounded, color: AppColors.accentBlue, size: 16),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'GPS Aktif: ${booking.routeLabel}',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

  void _showSosDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Bantuan Darurat SOS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: const Text(
          'Panggilan darurat akan membuka aplikasi Telepon ke nomor darurat 112.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _launchPhone(context, '112');
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Panggil 112'),
          ),
        ],
      ),
    );
  }
}
