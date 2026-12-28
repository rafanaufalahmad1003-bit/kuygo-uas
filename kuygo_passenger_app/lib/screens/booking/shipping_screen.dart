import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/payment_store.dart';
import '../../core/services/ride_booking_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/curved_navy_header.dart';
import '../../core/widgets/custom_button.dart';
import '../../select_destination_screen.dart';

class ShippingScreen extends StatefulWidget {
  const ShippingScreen({super.key});

  @override
  State<ShippingScreen> createState() => _ShippingScreenState();
}

class _ShippingScreenState extends State<ShippingScreen> {
  static const List<Map<String, String>> _couriers = [
    {'id': 'jne', 'name': 'JNE'},
    {'id': 'jnt', 'name': 'J&T'},
    {'id': 'sicepat', 'name': 'SiCepat'},
    {'id': 'anteraja', 'name': 'AnterAja'},
    {'id': 'pos', 'name': 'POS'},
  ];

  late final TextEditingController _originController;
  late final TextEditingController _destController;
  final TextEditingController _weightController =
      TextEditingController(text: '1');

  String _courier = 'jne';
  double? _originLat;
  double? _originLng;
  double? _destLat;
  double? _destLng;
  List<Map<String, dynamic>> _rates = [];
  int? _selectedRate;
  bool _loadingRates = false;
  bool _ordering = false;
  bool _simulated = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final booking = RideBookingStore.instance;
    _originController = TextEditingController(text: booking.pickupTitle);
    _destController = TextEditingController(text: booking.destinationTitle);
  }

  @override
  void dispose() {
    _originController.dispose();
    _destController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  String _rupiah(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return 'Rp $buffer';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.primaryDark),
    );
  }

  Future<void> _checkRates() async {
    if (_loadingRates) return;
    final origin = _originController.text.trim();
    final destination = _destController.text.trim();
    final kg = int.tryParse(_weightController.text.trim()) ?? 0;

    if (origin.isEmpty || destination.isEmpty) {
      _showMessage('Isi alamat asal dan tujuan terlebih dahulu');
      return;
    }
    if (kg < 1 || kg > 50) {
      _showMessage('Berat paket harus 1 sampai 50 kg');
      return;
    }

    setState(() {
      _loadingRates = true;
      _error = null;
      _rates = [];
      _selectedRate = null;
    });

    final res = await ApiService.instance.shippingRates(
      origin: origin,
      destination: destination,
      weight: kg * 1000,
      courier: _courier,
    );
    if (!mounted) return;

    setState(() {
      _loadingRates = false;
      if (res.success && res.data != null) {
        final raw = res.data!['rates'];
        _rates = raw is List
            ? raw.whereType<Map<String, dynamic>>().toList()
            : [];
        _simulated = res.data!['simulated'] == true;
        if (_rates.isEmpty) {
          _error = 'Layanan ekspedisi tidak tersedia untuk rute ini';
        }
      } else {
        _error = res.errorMessage ?? 'Gagal menghitung ongkos kirim';
      }
    });
  }

  Future<void> _placeOrder() async {
    if (_ordering || _selectedRate == null) return;
    final rate = _rates[_selectedRate!];
    final origin = _originController.text.trim();
    final destination = _destController.text.trim();
    final cost = (rate['cost'] as num?)?.toInt() ?? 0;
    final courierName = (rate['courier_name'] ?? '').toString();
    final service = (rate['service'] ?? '').toString();
    final label = '$courierName $service'.trim();
    final price = _rupiah(cost);

    final booking = RideBookingStore.instance;
    setState(() => _ordering = true);

    booking
      ..clearOrder()
      ..setShipmentRoute(origin: origin, destination: destination)
      ..setRideSelection(rideTitle: 'KuyGo Kirim - $label', price: price);

    if (_originLat != null && _originLng != null) {
      booking.setPickup(
        title: origin,
        address: origin,
        latitude: _originLat,
        longitude: _originLng,
      );
    }
    if (_destLat != null && _destLng != null) {
      booking.setDestination(
        title: destination,
        address: destination,
        latitude: _destLat,
        longitude: _destLng,
      );
    }

    final res = await ApiService.instance.createOrder(
      pickup: origin,
      destination: destination,
      rideType: booking.rideType,
      fareText: price,
      distanceKm: booking.distanceKm,
      durationMinutes: booking.estimatedMinutes,
      paymentMethod: PaymentStore.instance.selectedId,
    );
    if (!mounted) return;

    if (res.success) {
      booking.orderId = (res.data?['id'] as num?)?.toInt();
      booking.orderCode = res.data?['order_code'] as String?;
    }

    // Sinkronkan order KuyGo Kirim ke Firestore agar langsung muncul di HP Driver.
    booking.firestoreOrderId = await FirebaseService.instance.createOrder(
      pickupTitle: origin,
      pickupAddress: origin,
      pickupLat: booking.pickupCoords.latitude,
      pickupLng: booking.pickupCoords.longitude,
      destinationTitle: destination,
      destinationAddress: destination,
      destLat: booking.destinationCoords.latitude,
      destLng: booking.destinationCoords.longitude,
      rideType: booking.rideType,
      fareText: price,
      distanceKm: booking.distanceKm,
      durationMinutes: booking.estimatedMinutes,
      orderCode: booking.orderCode,
    );

    if (!mounted) return;
    setState(() => _ordering = false);
    if (res.success || booking.firestoreOrderId != null) {
      Navigator.pushNamed(context, AppConstants.searchingDriverRoute);
    } else {
      _showMessage(res.errorMessage ?? 'Gagal membuat pesanan');
    }
  }

  Future<void> _pickLocation({
    required TextEditingController target,
    required String title,
    required String searchHint,
  }) async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectDestinationScreen(
          title: title,
          searchHint: searchHint,
          confirmLabel: 'Gunakan lokasi ini',
          confirmOnSelect: false,
        ),
      ),
    );
    if (!mounted || result == null) return;
    final name = (result['title'] ?? '').toString().trim();
    final address = (result['address'] ?? '').toString().trim();
    final display = address.isNotEmpty && address != name
        ? '$name, $address'
        : name;
    if (display.isNotEmpty) {
      final lat = result['latitude'];
      final lng = result['longitude'];
      setState(() {
        target.text = display;
        if (target == _originController && lat is num && lng is num) {
          _originLat = lat.toDouble();
          _originLng = lng.toDouble();
        } else if (target == _destController && lat is num && lng is num) {
          _destLat = lat.toDouble();
          _destLng = lng.toDouble();
        }
      });
    }
  }

  Future<void> _pickCourierDropOff(String courierName) async {
    await _pickLocation(
      target: _destController,
      title: 'Lokasi $courierName Terdekat',
      searchHint: 'Cari $courierName Lhokseumawe',
    );
  }

  @override
  Widget build(BuildContext context) {
    final courierName = _couriers.firstWhere(
      (c) => c['id'] == _courier,
      orElse: () => _couriers.first,
    )['name']!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CurvedNavyHeader(
              title: 'KuyGo Kirim',
              showBackButton: true,
              bottomPadding: 20,
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.grey200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Detail Paket',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _originController,
                      label: 'Lokasi jemput barang',
                      icon: Icons.my_location_rounded,
                      iconColor: AppColors.success,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _pickLocation(
                          target: _originController,
                          title: 'Pilih Lokasi Jemput Barang',
                          searchHint: 'Cari lokasi jemput...',
                        ),
                        icon: const Icon(Icons.map_outlined, size: 16),
                        label: const Text('Pilih dari Peta', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildField(
                      controller: _destController,
                      label: 'Lokasi antar / Drop-off kurir',
                      icon: Icons.location_on_rounded,
                      iconColor: AppColors.error,
                    ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 0,
                      children: [
                        TextButton.icon(
                          onPressed: () => _pickCourierDropOff(
                            _couriers.firstWhere(
                              (c) => c['id'] == _courier,
                              orElse: () => _couriers.first,
                            )['name']!,
                          ),
                          icon: const Icon(Icons.local_shipping_outlined, size: 16),
                          label: Text(
                            'Cari Gerai ${_couriers.firstWhere((c) => c['id'] == _courier, orElse: () => _couriers.first)['name']}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _pickLocation(
                            target: _destController,
                            title: 'Pilih Lokasi Antar Barang',
                            searchHint: 'Cari tujuan pengiriman...',
                          ),
                          icon: const Icon(Icons.map_outlined, size: 16),
                          label: const Text('Pilih dari Peta', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _weightController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Berat paket (kg)',
                        prefixIcon: const Icon(
                          Icons.scale_rounded,
                          color: AppColors.primaryDark,
                        ),
                        filled: true,
                        fillColor: AppColors.grey50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Ekspedisi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _couriers.map((c) {
                        final selected = c['id'] == _courier;
                        return ChoiceChip(
                          label: Text(c['name']!),
                          selected: selected,
                          onSelected: (_) {
                            setState(() {
                              _courier = c['id']!;
                              _rates = [];
                              _selectedRate = null;
                              _error = null;
                            });
                          },
                          selectedColor: AppColors.primaryDark,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? AppColors.white
                                : AppColors.textPrimary,
                          ),
                          backgroundColor: AppColors.grey100,
                          side: BorderSide.none,
                          showCheckmark: false,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    CustomButton(
                      text: 'Cek Ongkir $courierName',
                      icon: Icons.search_rounded,
                      isLoading: _loadingRates,
                      onPressed: _loadingRates ? null : _checkRates,
                    ),
                  ],
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                ),
              ),
            if (_rates.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Pilih Layanan Ekspedisi',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (_simulated)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warningLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Tarif simulasi',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: List.generate(_rates.length, (index) {
                    final rate = _rates[index];
                    final selected = _selectedRate == index;
                    final cost = (rate['cost'] as num?)?.toInt() ?? 0;
                    final etd = (rate['etd'] ?? '').toString();
                    final desc = (rate['description'] ?? '').toString();
                    final name =
                        '${rate['courier_name'] ?? ''} ${rate['service'] ?? ''}'
                            .trim();

                    return GestureDetector(
                      onTap: () => setState(() => _selectedRate = index),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? AppColors.accentBlue
                                : AppColors.grey200,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primaryDark
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.local_shipping_rounded,
                                color: AppColors.primaryDark,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      if (etd.isNotEmpty) 'Estimasi $etd',
                                      if (desc.isNotEmpty) desc,
                                    ].join(' • '),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _rupiah(cost),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Icon(
                                  selected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  size: 20,
                                  color: selected
                                      ? AppColors.accentBlue
                                      : AppColors.grey400,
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: CustomButton(
                  text: 'Pesan Kurir Sekarang',
                  isLoading: _ordering,
                  onPressed: _ordering || _selectedRate == null
                      ? null
                      : _placeOrder,
                ),
              ),
            ] else
              const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color iconColor,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: iconColor),
        filled: true,
        fillColor: AppColors.grey50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
