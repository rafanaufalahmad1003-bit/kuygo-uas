import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/curved_navy_header.dart';

class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({super.key});

  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  List<Map<String, dynamic>>? _trips;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await ApiService.instance.fetchPassengerOrders();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.success) {
        _trips = (res.data ?? []).map(_mapOrder).toList();
      } else {
        _trips = const [];
        _error = res.errorMessage ?? 'Gagal memuat riwayat perjalanan';
      }
    });
  }

  Map<String, dynamic> _mapOrder(Map<String, dynamic> order) {
    final rawType = order['ride_type'];
    final rideType = rawType is String && rawType.trim().isNotEmpty
        ? rawType.trim()
        : 'KuyRide Motor';
    final lowerType = rideType.toLowerCase();
    final isCar = lowerType.contains('car') || lowerType.contains('mobil');

    final status = (order['status'] as String?) ?? 'pending';
    late final String statusLabel;
    late final Color statusColor;
    late final Color statusBg;
    switch (status) {
      case 'completed':
        statusLabel = 'Selesai';
        statusColor = AppColors.success;
        statusBg = AppColors.successLight;
      case 'cancelled':
        statusLabel = 'Dibatalkan';
        statusColor = AppColors.error;
        statusBg = AppColors.errorLight;
      case 'accepted':
      case 'on_trip':
      case 'arrived':
        statusLabel = status == 'arrived' ? 'Sampai Tujuan' : 'Berlangsung';
        statusColor = AppColors.info;
        statusBg = AppColors.infoLight;
      default:
        statusLabel = 'Menunggu';
        statusColor = AppColors.warning;
        statusBg = AppColors.warningLight;
    }

    final fare = order['fare'];
    final fareAmount = fare is num ? fare.toInt() : int.tryParse('$fare') ?? 0;
    final orderedAt = DateTime.tryParse(
      '${order['ordered_at'] ?? order['created_at'] ?? ''}',
    )?.toLocal();

    return {
      'title': rideType,
      'icon': isCar ? Icons.directions_car_rounded : Icons.two_wheeler_rounded,
      'date': orderedAt == null ? '-' : _formatDate(orderedAt),
      'pickup': (order['pickup_address'] as String?) ?? '-',
      'destination': (order['destination_address'] as String?) ?? '-',
      'price': 'Rp ${_formatRupiah(fareAmount)}',
      'status': statusLabel,
      'statusColor': statusColor,
      'statusBg': statusBg,
    };
  }

  static String _formatDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '${d.day} ${months[d.month - 1]} ${d.year}, $hh:$mm';
  }

  static String _formatRupiah(int amount) {
    final raw = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) buffer.write('.');
      buffer.write(raw[i]);
    }
    return buffer.toString();
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String subtitle,
    bool showRetry = false,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: AppColors.grey400),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (showRetry) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Coba Lagi'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  side: const BorderSide(color: AppColors.primaryDark),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trips = _trips ?? const <Map<String, dynamic>>[];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ── Curved Navy Header (matching Figma Row 5 Screen 4) ──
          const CurvedNavyHeader(
            title: 'Riwayat Perjalanan',
            showBackButton: false,
            bottomPadding: 20,
          ),

          // ── Trip Cards List ──
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : trips.isEmpty
                    ? _buildMessage(
                        icon: _error != null
                            ? Icons.cloud_off_rounded
                            : Icons.receipt_long_rounded,
                        title: _error != null
                            ? 'Tidak dapat memuat riwayat'
                            : 'Belum ada perjalanan',
                        subtitle: _error ??
                            'Pesanan yang kamu buat akan muncul di sini.',
                        showRetry: _error != null,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 16),
                        itemCount: trips.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final trip = trips[index];

                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.grey200),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryDark
                                                .withValues(alpha: 0.08),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Icon(
                                            trip['icon'] as IconData,
                                            size: 20,
                                            color: AppColors.primaryDark,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              trip['title'] as String,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            Text(
                                              trip['date'] as String,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: trip['statusBg'] as Color,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        trip['status'] as String,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: trip['statusColor'] as Color,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Divider(height: 1),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(Icons.my_location_rounded,
                                        size: 14, color: AppColors.success),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        trip['pickup'] as String,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      trip['price'] as String,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_rounded,
                                        size: 14, color: AppColors.error),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        trip['destination'] as String,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.pushNamed(
                                        context,
                                        AppConstants.selectRideRoute,
                                        arguments: trip['destination'],
                                      );
                                    },
                                    icon: const Icon(Icons.refresh_rounded,
                                        size: 14,
                                        color: AppColors.accentBlue),
                                    label: const Text('Pesan Lagi',
                                        style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.accentBlue)),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                          color: AppColors.accentBlue),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 4),
                                      minimumSize: const Size(0, 32),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(16)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),

      // ── Bottom Navigation Bar (4 items, Aktivitas active) ──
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
          currentIndex: 2,
          onTap: (index) {
            if (index == 0) {
              Navigator.pushReplacementNamed(context, AppConstants.homeRoute);
            } else if (index == 1) {
              Navigator.pushReplacementNamed(
                  context, AppConstants.chatHistoryRoute);
            } else if (index == 3) {
              Navigator.pushReplacementNamed(
                  context, AppConstants.profileRoute);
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
}
