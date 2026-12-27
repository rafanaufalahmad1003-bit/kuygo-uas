import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/ride_booking_store.dart';
import '../../core/services/location_service.dart';
import '../../core/widgets/curved_navy_header.dart';
import '../../select_destination_screen.dart';
import '../booking/shipping_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentNavIndex = 0;
  int _serviceSlideIndex = 0;
  final PageController _servicePageController = PageController(
    viewportFraction: 0.92,
  );

  // ═══ STATE PENJEMPUTAN & TUJUAN YANG DIPILIH ═══
  String _pickupTitle = RideBookingStore.instance.pickupTitle;
  String _pickupAddress = RideBookingStore.instance.pickupAddress;
  Map<String, dynamic>? _selectedDestination;

  LocationStatus? _locationStatus;
  bool _checkingLocation = false;
  bool _proceedWithDefaultLocation = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrentLocation(showPrompt: true);
    });
  }

  @override
  void dispose() {
    _servicePageController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _locationStatus != LocationStatus.success) {
      _loadCurrentLocation();
    }
  }

  Future<void> _loadCurrentLocation({bool showPrompt = false}) async {
    if (_checkingLocation) return;
    _checkingLocation = true;
    final res = await LocationService.requestCurrentLocation();
    _checkingLocation = false;
    if (!mounted) return;

    setState(() => _locationStatus = res.status);
    if (res.isSuccess && res.coords != null) {
      final coords = res.coords!;
      final address = res.address ?? LocationService.formatCoords(coords);
      final title = (res.address != null && res.address!.isNotEmpty)
          ? res.address!.split(',').first.trim()
          : 'Lokasi Saat Ini';
      RideBookingStore.instance.setPickup(
        title: title,
        address: address,
        latitude: coords.latitude,
        longitude: coords.longitude,
      );
      _proceedWithDefaultLocation = false;
      setState(() {
        _pickupTitle = title;
        _pickupAddress = address;
      });
    } else if (showPrompt) {
      _showLocationNudge(res.status);
    }
  }

  Future<void> _openLocationSettingsFor(LocationStatus? status) async {
    if (status == LocationStatus.permissionDeniedForever) {
      await LocationService.openAppSettings();
    } else {
      await LocationService.openLocationSettings();
    }
  }

  String _locationMessage(LocationStatus? status, {required bool short}) {
    if (status == LocationStatus.permissionDeniedForever) {
      return 'Izin lokasi ditolak permanen. Aktifkan izin lokasi untuk KuyGo di Pengaturan agar driver bisa menemukan titik jemput Anda.';
    }
    return short
        ? 'Nyalakan fitur lokasi (GPS) agar driver bisa menemukan titik jemput Anda. Untuk sementara aplikasi memakai lokasi default UNIMAL.'
        : 'Hidupkan GPS dan izin lokasi agar driver bisa menemukan titik jemput Anda. Tanpa lokasi aktif, aplikasi memakai lokasi default (UNIMAL).';
  }

  void _showLocationNudge(LocationStatus status) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aktifkan Lokasi'),
        content: Text(_locationMessage(status, short: true)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Pakai Lokasi Default'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openLocationSettingsFor(status);
            },
            child: const Text('Aktifkan Lokasi'),
          ),
        ],
      ),
    );
  }

  /// Wajibkan GPS aktif sebelum mencari driver; pengguna masih bisa memilih
  /// lanjut dengan lokasi default UNIMAL.
  Future<bool> _ensureLocationForBooking() async {
    if (_locationStatus == LocationStatus.success ||
        _proceedWithDefaultLocation) {
      return true;
    }
    final useDefault = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aktifkan Lokasi'),
        content: Text(_locationMessage(_locationStatus, short: false)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Pakai Lokasi Default'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Aktifkan Lokasi'),
          ),
        ],
      ),
    );
    if (!mounted) return false;
    if (useDefault == true) {
      _proceedWithDefaultLocation = true;
      return true;
    }
    if (useDefault == false) {
      await _openLocationSettingsFor(_locationStatus);
    }
    return false;
  }

  Future<void> _navigateToSelectRide([Map<String, dynamic>? destination]) async {
    final allowed = await _ensureLocationForBooking();
    if (!allowed || !mounted) return;
    final dest = destination ?? _selectedDestination;
    if (dest != null) {
      RideBookingStore.instance.setDestinationFromArg(dest);
    }
    Navigator.pushNamed(
      context,
      AppConstants.selectRideRoute,
      arguments: dest,
    );
  }

  /// Buka halaman pilih lokasi jemput realtime
  Future<void> _openPickupPicker() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => SelectDestinationScreen(
          currentPickupAddress: _pickupAddress,
          title: 'Pilih lokasi jemput',
          searchHint: 'Cari titik penjemputan',
          confirmLabel: 'Gunakan titik jemput ini',
        ),
      ),
    );

    if (result != null && mounted) {
      final title = (result['title'] as String?) ?? _pickupTitle;
      final address = (result['address'] as String?) ?? title;
      final lat = result['latitude'];
      final lng = result['longitude'];
      RideBookingStore.instance.setPickup(
        title: title,
        address: address,
        latitude: lat is num ? lat.toDouble() : null,
        longitude: lng is num ? lng.toDouble() : null,
      );
      setState(() {
        _pickupTitle = title;
        _pickupAddress = address;
      });
    }
  }

  /// Buka halaman pilih tujuan realtime dan langsung lanjut ke halaman Pilih Layanan / Perjalanan
  Future<void> _openRealtimeDestinationPicker() async {
    final allowed = await _ensureLocationForBooking();
    if (!allowed || !mounted) return;
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => SelectDestinationScreen(
          currentPickupAddress: _pickupAddress,
          confirmOnSelect: true,
        ),
      ),
    );

    if (result != null && mounted) {
      final enriched = <String, dynamic>{
        ...result,
        'pickupTitle': _pickupTitle,
        'pickupAddress': _pickupAddress,
      };
      setState(() {
        _selectedDestination = enriched;
      });
      _navigateToSelectRide(enriched);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Curved Navy Header matching Figma ──
            CurvedNavyHeader(
              showBackButton: false,
              bottomPadding: 24,
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _openPickupPicker,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lokasi Anda Saat Ini',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.white.withValues(alpha: 0.75),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.location_on, color: AppColors.accentBlue, size: 16),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  _pickupAddress,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.white, size: 20),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Notification Bell
                  GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(context, AppConstants.notificationRoute);
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(Icons.notifications_outlined, color: AppColors.white, size: 22),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.error,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // User Avatar
                  GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(context, AppConstants.profileRoute);
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.white, width: 1.5),
                      ),
                      child: const Icon(Icons.person, color: AppColors.white, size: 22),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Main Search & Route Card (as seen in Figma) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Pickup input row
                    InkWell(
                      onTap: _openPickupPicker,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.accentBlue.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.my_location_rounded, color: AppColors.accentBlue, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Lokasi Penjemputan',
                                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                  Text(
                                    _pickupTitle,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: AppColors.grey400, size: 20),
                          ],
                        ),
                      ),
                    ),

                    const Divider(height: 12, indent: 44),

                    // ═══════════════════════════════════════════════
                    // DESTINATION INPUT ROW → REALTIME SEARCH
                    // ═══════════════════════════════════════════════
                    InkWell(
                      onTap: _openRealtimeDestinationPicker,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _selectedDestination != null
                                    ? Colors.green.withValues(alpha: 0.12)
                                    : AppColors.error.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _selectedDestination != null
                                    ? Icons.check_circle_rounded
                                    : Icons.location_on_rounded,
                                color: _selectedDestination != null
                                    ? Colors.green
                                    : AppColors.error,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Tujuan Anda',
                                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                  Text(
                                    _selectedDestination != null
                                        ? _selectedDestination!['title']
                                        : 'Mau pergi ke mana?',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: _selectedDestination != null
                                          ? AppColors.textPrimary
                                          : AppColors.accentBlue,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: AppColors.grey400, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ═══ INFO TUJUAN TERPILIH ═══
            if (_selectedDestination != null) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: InkWell(
                  onTap: () => _navigateToSelectRide(),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.green.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedDestination!['title'] ?? '',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
                              ),
                              Text(
                                _selectedDestination!['address'] ?? '',
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryDark,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Pesan',
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => setState(() => _selectedDestination = null),
                          child: const Icon(Icons.close, color: AppColors.grey400, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 20),

            // ── Section Title: Layanan Kami ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: const Text(
                'Layanan Kendaraan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ── Swipeable Service Banner: KuyGo Motor ↔ KuyGo Mobil ──
            SizedBox(
              height: 152,
              child: PageView(
                controller: _servicePageController,
                onPageChanged: (index) {
                  setState(() => _serviceSlideIndex = index);
                },
                children: [
                  _buildServiceBannerCard(
                    title: 'KuyGo Motor',
                    subtitle: 'Perjalanan cepat, aman & hemat setiap saat',
                    badge: 'Populer',
                    icon: Icons.two_wheeler_rounded,
                    gradientColors: const [
                      AppColors.primaryDark,
                      Color(0xFF163B6B),
                    ],
                  ),
                  _buildServiceBannerCard(
                    title: 'KuyGo Mobil',
                    subtitle: 'Nyaman untuk 1–6 penumpang & perjalanan jauh',
                    badge: 'Ber-AC',
                    icon: Icons.directions_car_rounded,
                    gradientColors: const [
                      Color(0xFF0E4D92),
                      Color(0xFF1D4ED8),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(2, (index) {
                final active = _serviceSlideIndex == index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 20 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primaryDark : AppColors.grey300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),

            const SizedBox(height: 12),

            // ── KuyGo Kirim (Ekspedisi) Card ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ShippingScreen(),
                    ),
                  );
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.grey200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.local_shipping_rounded,
                          color: AppColors.warning,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'KuyGo Kirim',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Kirim paket via JNE, J&T, SiCepat, AnterAja & POS',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.grey400,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ── Map Route Preview Box (as seen in Figma) ──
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
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    children: [
                      // Real Live OpenStreetMap centered on UNIMAL Bukit Indah
                      FlutterMap(
                        options: MapOptions(
                          initialCenter: RideBookingStore.instance.pickupCoords,
                          initialZoom: 14.5,
                          interactionOptions: InteractionOptions(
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
                                points: [
                                  RideBookingStore.instance.pickupCoords,
                                  const LatLng(5.1812, 97.1445), // Simpang Jam
                                  const LatLng(5.1825, 97.1472), // Cunda
                                  const LatLng(5.1805, 97.1510), // Suzuya Mall
                                ],
                                strokeWidth: 4.5,
                                color: AppColors.accentBlue,
                              ),
                            ],
                          ),
                          MarkerLayer(
                            markers: [
                              // Pickup Marker (lokasi GPS perangkat / fallback UNIMAL)
                              Marker(
                                point: RideBookingStore.instance.pickupCoords,
                                width: 38,
                                height: 38,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryDark,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 4),
                                    ],
                                  ),
                                  child: const Icon(Icons.two_wheeler_rounded, color: Colors.white, size: 20),
                                ),
                              ),
                              // Destination Marker Suzuya
                              Marker(
                                point: const LatLng(5.1805, 97.1510),
                                width: 38,
                                height: 38,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 4),
                                    ],
                                  ),
                                  child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 20),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Time tag pill
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.primaryDark,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.timer_outlined, size: 14, color: AppColors.accentBlue),
                              SizedBox(width: 5),
                              Text(
                                '15 mnt ke Lhokseumawe • UNIMAL',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Interactive Action Button
                      Positioned(
                        bottom: 10,
                        right: 10,
                        child: GestureDetector(
                          onTap: () {
                            _navigateToSelectRide({
                              'title': 'Suzuya Mall Lhokseumawe',
                              'address': 'Jl. Samudera No.1, Banda Sakti, Kota Lhokseumawe',
                              'latitude': 5.1805,
                              'longitude': 97.1510,
                              'pickupTitle': _pickupTitle,
                              'pickupAddress': _pickupAddress,
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 5),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.near_me_rounded, size: 14, color: AppColors.accentBlue),
                                SizedBox(width: 4),
                                Text(
                                  'Pesan Rute Ini',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),

      // ── 4 Items Bottom Navigation Bar (Beranda, Chat, Aktivitas, Profil) ──
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentNavIndex,
          onTap: (index) {
            if (index == 1) {
              Navigator.pushNamed(context, AppConstants.chatHistoryRoute);
            } else if (index == 2) {
              Navigator.pushNamed(context, AppConstants.tripHistoryRoute);
            } else if (index == 3) {
              Navigator.pushNamed(context, AppConstants.profileRoute);
            } else {
              setState(() => _currentNavIndex = index);
            }
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.white,
          selectedItemColor: AppColors.primaryDark,
          unselectedItemColor: AppColors.grey400,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_rounded),
              label: 'Chat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_rounded),
              label: 'Aktivitas',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceBannerCard({
    required String title,
    required String subtitle,
    required String badge,
    required IconData icon,
    required List<Color> gradientColors,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: GestureDetector(
        onTap: () {
          if (_selectedDestination != null) {
            _navigateToSelectRide();
          } else {
            _openRealtimeDestinationPicker();
          }
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: gradientColors.first.withValues(alpha: 0.24),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -8,
                bottom: -10,
                child: Icon(
                  icon,
                  size: 92,
                  color: AppColors.white.withValues(alpha: 0.10),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: AppColors.white, size: 26),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.white.withValues(alpha: 0.80),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
