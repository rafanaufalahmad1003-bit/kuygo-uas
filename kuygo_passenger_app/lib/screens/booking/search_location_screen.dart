import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/ride_booking_store.dart';
import '../../core/widgets/curved_navy_header.dart';

class SearchLocationScreen extends StatefulWidget {
  const SearchLocationScreen({super.key});

  @override
  State<SearchLocationScreen> createState() => _SearchLocationScreenState();
}

class _SearchLocationScreenState extends State<SearchLocationScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  final List<Map<String, dynamic>> _destinations = [
    {
      'title': 'Kampus Bukit Indah UNIMAL',
      'address': 'Jl. Medan - Banda Aceh, Blang Pulo, Muara Satu',
      'latitude': 5.1801,
      'longitude': 97.1424,
    },
    {
      'title': 'Kampus Utama Reuleuet UNIMAL',
      'address': 'Jl. Cot Tengku Nie, Reuleuet, Muara Batu, Aceh Utara',
      'latitude': 5.2028,
      'longitude': 97.0642,
    },
    {
      'title': 'Suzuya Mall Lhokseumawe',
      'address': 'Jl. Samudera No.1, Banda Sakti, Kota Lhokseumawe',
      'latitude': 5.1805,
      'longitude': 97.1510,
    },
    {
      'title': 'Simpang Jam Lhokseumawe',
      'address': 'Pusat Kota Lhokseumawe, Banda Sakti',
      'latitude': 5.1812,
      'longitude': 97.1445,
    },
    {
      'title': 'Kampus Cunda UNIMAL (Kedokteran)',
      'address': 'Jl. Meurasi, Uteun Kot, Muara Dua, Lhokseumawe',
      'latitude': 5.1726,
      'longitude': 97.1458,
    },
    {
      'title': 'Terminal Bus Tipe A Lhokseumawe',
      'address': 'Meunasah Mee, Muara Dua, Kota Lhokseumawe',
      'latitude': 5.1684,
      'longitude': 97.1398,
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSelectPlace(Map<String, dynamic> place) {
    RideBookingStore.instance.setDestinationFromArg(place);
    Navigator.pushNamed(
      context,
      AppConstants.selectRideRoute,
      arguments: place,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.trim().isEmpty
        ? _destinations
        : _destinations.where((place) {
            final q = _query.trim().toLowerCase();
            final title = (place['title'] as String).toLowerCase();
            final address = (place['address'] as String).toLowerCase();
            return title.contains(q) || address.contains(q);
          }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ── Curved Navy Header (matching Figma Frame 4) ──
          CurvedNavyHeader(
            title: 'Pilih Tujuan',
            showBackButton: true,
            bottomPadding: 20,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (val) => setState(() => _query = val),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    icon: const Icon(Icons.search_rounded, color: AppColors.grey500, size: 22),
                    hintText: 'Cari tujuan Anda...',
                    hintStyle: const TextStyle(fontSize: 13, color: AppColors.textHint),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, color: AppColors.grey500, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                  onSubmitted: (val) {
                    if (val.trim().isNotEmpty) {
                      _onSelectPlace({
                        'title': val.trim(),
                        'address': val.trim(),
                      });
                    }
                  },
                ),
              ),
            ),
          ),

          // ── Recent Destinations List (matching Figma Frame 4) ──
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_outlined, size: 44, color: AppColors.grey400),
                          const SizedBox(height: 10),
                          Text(
                            'Pilih "$_query" sebagai tujuan?',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () => _onSelectPlace({
                              'title': _query.trim(),
                              'address': _query.trim(),
                            }),
                            child: const Text('Lanjut Pilih Kendaraan'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, indent: 46),
                    itemBuilder: (context, index) {
                      final place = filtered[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        leading: const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.primaryDark,
                          size: 24,
                        ),
                        title: Text(
                          place['title'] as String,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          place['address'] as String,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.grey400,
                          size: 20,
                        ),
                        onTap: () => _onSelectPlace(place),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
