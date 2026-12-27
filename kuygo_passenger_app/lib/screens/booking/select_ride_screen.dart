import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/osrm_route_service.dart';
import '../../core/services/payment_store.dart';
import '../../core/services/ride_booking_store.dart';
import '../../core/widgets/curved_navy_header.dart';
import '../../core/widgets/custom_button.dart';

class SelectRideScreen extends StatefulWidget {
  const SelectRideScreen({super.key});

  @override
  State<SelectRideScreen> createState() => _SelectRideScreenState();
}

class _SelectRideScreenState extends State<SelectRideScreen> {
  int _selectedType = 0; // 0: Motor, 1: Mobil
  int _selectedVehicle = 0;
  bool _submitting = false;

  double? _routeDistanceKm;
  int? _routeDurationMinutes;
  List<LatLng> _routePoints = const [];
  bool _directionsRequested = false;

  void _loadDirections(RideBookingStore booking) {
    if (_directionsRequested) return;
    _directionsRequested = true;
    final pickup = booking.pickupCoords;
    final dest = booking.destinationCoords;
    _routePoints = [pickup, dest];

    // Ambil rute jalan asli via OSRM (gratis, tanpa API key)
    OsrmRouteService.fetchRoute(origin: pickup, destination: dest).then((route) {
      if (!mounted || route == null) return;
      setState(() {
        _routePoints = route.points;
        _routeDistanceKm = route.distanceKm;
        _routeDurationMinutes = route.durationMinutes;
      });
    });

    ApiService.instance
        .fetchDirections(
          originLat: pickup.latitude,
          originLng: pickup.longitude,
          destinationLat: dest.latitude,
          destinationLng: dest.longitude,
        )
        .then((res) {
      if (!mounted || !res.success || res.data == null) return;
      final km = res.data!['distance_km'];
      final mins = res.data!['duration_minutes'];
      setState(() {
        if (km is num) _routeDistanceKm = km.toDouble();
        if (mins is num) _routeDurationMinutes = mins.toInt();
      });
    });
  }

  Future<void> _bookNow(
    RideBookingStore booking,
    List<Map<String, dynamic>> options, {
    required double distanceKm,
    required int durationMinutes,
  }) async {
    if (_submitting) return;
    final chosen = options[_selectedVehicle];
    final rideTitle = chosen['title'] as String;
    final price = chosen['price'] as String;

    setState(() => _submitting = true);
    booking
      ..clearOrder()
      ..setRideSelection(rideTitle: rideTitle, price: price);

    final res = await ApiService.instance.createOrder(
      pickup: booking.pickupTitle,
      destination: booking.destinationTitle,
      rideType: rideTitle,
      fareText: price,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      paymentMethod: PaymentStore.instance.selectedId,
    );
    if (res.success) {
      booking.orderId = (res.data?['id'] as num?)?.toInt();
      booking.orderCode = res.data?['order_code'] as String?;
    }

    // Sinkronkan order ke Firestore agar Driver yang Online langsung melihatnya real-time.
    booking.firestoreOrderId = await FirebaseService.instance.createOrder(
      pickupTitle: booking.pickupTitle,
      pickupAddress: booking.pickupAddress,
      pickupLat: booking.pickupCoords.latitude,
      pickupLng: booking.pickupCoords.longitude,
      destinationTitle: booking.destinationTitle,
      destinationAddress: booking.destinationAddress,
      destLat: booking.destinationCoords.latitude,
      destLng: booking.destinationCoords.longitude,
      rideType: rideTitle,
      fareText: price,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      orderCode: booking.orderCode,
    );

    if (!mounted) return;
    setState(() => _submitting = false);
    Navigator.pushNamed(context, AppConstants.searchingDriverRoute);
  }

  static String _formatRupiah(int amount) {
    final s = amount.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp $buf';
  }

  /// Hitung tarif dinamis mengikuti skema umum Gojek/ride-hailing Indonesia:
  /// tarif dasar mencakup 2 km pertama, sisanya per km, dibulatkan ke Rp 1.000.
  static int _calculateFare({
    required double distanceKm,
    required int baseFare,
    required int perKmRate,
    required int minFare,
  }) {
    final extraKm = distanceKm > 2.0 ? (distanceKm - 2.0) : 0.0;
    final raw = baseFare + (extraKm * perKmRate);
    final rounded = ((raw / 1000).ceil() * 1000).toInt();
    return rounded < minFare ? minFare : rounded;
  }

  List<Map<String, dynamic>> _buildMotorOptions(
    double distanceKm,
    int durationMinutes,
  ) {
    final motorFare = _calculateFare(
      distanceKm: distanceKm,
      baseFare: 8000,
      perKmRate: 2500,
      minFare: 8000,
    );
    final hematFare = _calculateFare(
      distanceKm: distanceKm,
      baseFare: 7000,
      perKmRate: 2000,
      minFare: 7000,
    );
    return [
      {
        'title': 'KuyRide Motor',
        'icon': Icons.two_wheeler_rounded,
        'desc': '1 Penumpang • ~$durationMinutes mnt',
        'price': _formatRupiah(motorFare),
      },
      {
        'title': 'KuyRide Hemat',
        'icon': Icons.electric_moped_rounded,
        'desc': '1 Penumpang • ~${durationMinutes + 2} mnt',
        'price': _formatRupiah(hematFare),
      },
    ];
  }

  List<Map<String, dynamic>> _buildCarOptions(
    double distanceKm,
    int durationMinutes,
  ) {
    final carFare = _calculateFare(
      distanceKm: distanceKm,
      baseFare: 15000,
      perKmRate: 4500,
      minFare: 15000,
    );
    final xlFare = _calculateFare(
      distanceKm: distanceKm,
      baseFare: 20000,
      perKmRate: 6000,
      minFare: 20000,
    );
    return [
      {
        'title': 'KuyCar Mobil',
        'icon': Icons.directions_car_rounded,
        'desc': '1-4 Penumpang • ~${durationMinutes + 2} mnt',
        'price': _formatRupiah(carFare),
      },
      {
        'title': 'KuyCar XL',
        'icon': Icons.airport_shuttle_rounded,
        'desc': '1-6 Penumpang • ~${durationMinutes + 4} mnt',
        'price': _formatRupiah(xlFare),
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final rawArg = ModalRoute.of(context)?.settings.arguments;
    final booking = RideBookingStore.instance;
    if (rawArg != null) {
      booking.setDestinationFromArg(rawArg);
    }
    _loadDirections(booking);

    final pickupTitle = booking.pickupTitle;
    final destTitle = booking.destinationTitle;
    final pickupCoords = booking.pickupCoords;
    final destCoords = booking.destinationCoords;
    final centerLat = (pickupCoords.latitude + destCoords.latitude) / 2;
    final centerLng = (pickupCoords.longitude + destCoords.longitude) / 2;
    final distanceKm = _routeDistanceKm ?? booking.distanceKm;
    final durationMinutes = _routeDurationMinutes ?? booking.estimatedMinutes;
    final distanceLabel =
        '${distanceKm.toStringAsFixed(1)} km • $durationMinutes menit';
    final currentOptions = _selectedType == 0
        ? _buildMotorOptions(distanceKm, durationMinutes)
        : _buildCarOptions(distanceKm, durationMinutes);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Curved Navy Header (matching Figma Row 3 Screen 1) ──
            const CurvedNavyHeader(
              title: 'Pilih Layanan',
              showBackButton: true,
              bottomPadding: 20,
            ),

            const SizedBox(height: 16),

            // ── Real OpenStreetMap Route Card (UNIMAL ➔ Lhokseumawe) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                height: 185,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.grey200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    children: [
                      FlutterMap(
                        options: MapOptions(
                          initialCenter: LatLng(centerLat, centerLng),
                          initialZoom: 13.8,
                          interactionOptions: const InteractionOptions(
                            flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                          ),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.kuygo.kuygo_passenger',
                          ),
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: _routePoints.length >= 2
                                    ? _routePoints
                                    : [pickupCoords, destCoords],
                                strokeWidth: 4.5,
                                color: AppColors.accentBlue,
                              ),
                            ],
                          ),
                          MarkerLayer(
                            markers: [
                              // Pickup Marker
                              Marker(
                                point: pickupCoords,
                                width: 108,
                                height: 38,
                                child: _buildMapBadge(pickupTitle, AppColors.success, Icons.my_location_rounded),
                              ),
                              // Destination Marker
                              Marker(
                                point: destCoords,
                                width: 130,
                                height: 38,
                                child: _buildMapBadge(destTitle, AppColors.error, Icons.location_on_rounded),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Distance and Duration Badge
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryDark,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.directions_bike_rounded, size: 14, color: AppColors.accentBlue),
                              const SizedBox(width: 4),
                              Text(
                                distanceLabel,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ── Selected Route Pill ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.grey200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.route_rounded, size: 18, color: AppColors.accentBlue),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$pickupTitle ➔ $destTitle',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ── Toggle Type: Motor / Mobil (matching Figma) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.grey100,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _selectedType = 0;
                          _selectedVehicle = 0;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _selectedType == 0 ? AppColors.primaryDark : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              'Motor',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _selectedType == 0 ? AppColors.white : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _selectedType = 1;
                          _selectedVehicle = 0;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _selectedType == 1 ? AppColors.primaryDark : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              'Mobil',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _selectedType == 1 ? AppColors.white : AppColors.textSecondary,
                              ),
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

            // ── Vehicle Cards (matching Figma) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: List.generate(currentOptions.length, (index) {
                  final item = currentOptions[index];
                  final isSelected = _selectedVehicle == index;

                  return GestureDetector(
                    onTap: () => setState(() => _selectedVehicle = index),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.white : AppColors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? AppColors.accentBlue : AppColors.grey200,
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: [
                          if (isSelected)
                            BoxShadow(
                              color: AppColors.accentBlue.withValues(alpha: 0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.primaryDark.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(item['icon'] as IconData, color: AppColors.primaryDark, size: 26),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['title'] as String,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item['desc'] as String,
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                item['price'] as String,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Icon(
                                isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                                color: isSelected ? AppColors.accentBlue : AppColors.grey400,
                                size: 20,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: 24),

            // ── Pesan Sekarang Button ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: CustomButton(
                text: 'Pesan Sekarang',
                isLoading: _submitting,
                onPressed: _submitting
                    ? null
                    : () => _bookNow(
                          booking,
                          currentOptions,
                          distanceKm: distanceKm,
                          durationMinutes: durationMinutes,
                        ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildMapBadge(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}