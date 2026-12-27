import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'core/services/api_service.dart';
import 'core/theme/app_theme.dart';

/// ============================================================================
/// DEBOUNCER - Menahan request 380ms agar tidak spam API setiap ketikan
/// ============================================================================
class Debouncer {
  final Duration delay;
  Timer? _timer;
  Debouncer({this.delay = const Duration(milliseconds: 380)});
  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }
  void dispose() => _timer?.cancel();
}

/// ============================================================================
/// MODEL DATA TEMPAT
/// ============================================================================
class PlaceItem {
  final String id;
  final String title;
  final String subtitle;
  final double? latitude;
  final double? longitude;

  PlaceItem({
    required this.id,
    required this.title,
    required this.subtitle,
    this.latitude,
    this.longitude,
  });

  factory PlaceItem.fromNominatim(Map<String, dynamic> json) {
    final displayName = json['display_name'] ?? '';
    final parts = displayName.split(',');
    final main = parts.isNotEmpty ? parts.first.trim() : displayName;
    final secondary =
        parts.length > 1 ? parts.sublist(1).join(',').trim() : '';
    return PlaceItem(
      id: json['place_id']?.toString() ?? '',
      title: main,
      subtitle: secondary,
      latitude: double.tryParse(json['lat']?.toString() ?? ''),
      longitude: double.tryParse(json['lon']?.toString() ?? ''),
    );
  }

  factory PlaceItem.fromBackend(Map<String, dynamic> json) {
    final lat = json['latitude'];
    final lng = json['longitude'];
    return PlaceItem(
      id: (json['place_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString().trim(),
      subtitle: (json['subtitle'] ?? '').toString().trim(),
      latitude: lat is num ? lat.toDouble() : double.tryParse('$lat'),
      longitude: lng is num ? lng.toDouble() : double.tryParse('$lng'),
    );
  }
}

/// ============================================================================
/// SERVICE PENCARIAN - Backend /maps/places (Google Maps), lalu fallback
/// Photon API (autocomplete POI/kampus/cafe lebih lengkap, gratis tanpa API Key)
/// dan OpenStreetMap Nominatim.
/// ============================================================================
class DestinationSearchService {
  static Future<List<PlaceItem>> searchPlaces(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return [];

    // 1. Backend /maps/places (pakai Google Maps jika API key diisi di server)
    final backend = await ApiService.instance.searchPlaces(clean);
    if (backend.success && backend.data != null) {
      final places = backend.data!
          .map(PlaceItem.fromBackend)
          .where((p) => p.title.isNotEmpty)
          .toList();
      if (places.isNotEmpty) return places;
    }

    // 2. Photon API (GRATIS, lebih pintar untuk autocomplete POI & typo)
    //    diprioritaskan di sekitar Lhokseumawe / Aceh.
    final photon = await _searchPhoton(clean);
    if (photon.isNotEmpty) return photon;

    // 3. Fallback OpenStreetMap Nominatim
    return _searchNominatim(clean);
  }

  static Future<List<PlaceItem>> _searchPhoton(String query) async {
    final url = Uri.parse(
      'https://photon.komoot.io/api/'
      '?q=${Uri.encodeComponent(query)}'
      '&limit=12'
      '&lat=5.1801&lon=97.1424'
      '&lang=en',
    );
    try {
      final response = await http
          .get(url, headers: {'User-Agent': 'KuyGo_Passenger_App/1.0'})
          .timeout(const Duration(seconds: 7));
      if (response.statusCode != 200) return [];
      final decoded = json.decode(response.body) as Map<String, dynamic>;
      final features = decoded['features'] as List<dynamic>? ?? const [];
      final results = <PlaceItem>[];
      for (final f in features) {
        if (f is! Map<String, dynamic>) continue;
        final props = f['properties'] as Map<String, dynamic>? ?? const {};
        final geom = f['geometry'] as Map<String, dynamic>? ?? const {};
        final coords = geom['coordinates'] as List<dynamic>? ?? const [];
        if (coords.length < 2) continue;

        final country = (props['country'] ?? '').toString().toLowerCase();
        if (country.isNotEmpty && !country.contains('indonesia')) continue;

        final name = (props['name'] ?? props['street'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        final subParts = [
          props['street'],
          props['district'] ?? props['suburb'],
          props['city'] ?? props['county'],
          props['state'],
        ]
            .map((e) => (e ?? '').toString().trim())
            .where((e) => e.isNotEmpty && e != name)
            .toList();

        results.add(PlaceItem(
          id: '${props['osm_id'] ?? name}',
          title: name,
          subtitle: subParts.join(', '),
          longitude: (coords[0] as num).toDouble(),
          latitude: (coords[1] as num).toDouble(),
        ));
      }
      return results;
    } catch (e) {
      debugPrint('Photon search error: $e');
      return [];
    }
  }

  static Future<List<PlaceItem>> _searchNominatim(String query) async {
    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search'
      '?q=${Uri.encodeComponent(query)}'
      '&format=json'
      '&addressdetails=1'
      '&countrycodes=id'
      '&limit=10',
    );
    try {
      final response = await http
          .get(url, headers: {'User-Agent': 'KuyGo_Passenger_App/1.0'})
          .timeout(const Duration(seconds: 7));
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        return data.map((item) => PlaceItem.fromNominatim(item)).toList();
      }
    } catch (e) {
      debugPrint('Search error: $e');
    }
    return [];
  }
}

/// ============================================================================
/// SCREEN PILIH TUJUAN — SESUAI DESAIN FIGMA
/// ============================================================================
class SelectDestinationScreen extends StatefulWidget {
  final String? currentPickupAddress;
  final String title;
  final String searchHint;
  final String confirmLabel;
  final bool confirmOnSelect;

  const SelectDestinationScreen({
    super.key,
    this.currentPickupAddress,
    this.title = 'Pilih tujuan',
    this.searchHint = 'Cari tujuan',
    this.confirmLabel = 'Gunakan lokasi ini',
    this.confirmOnSelect = false,
  });

  @override
  State<SelectDestinationScreen> createState() =>
      _SelectDestinationScreenState();
}

class _SelectDestinationScreenState extends State<SelectDestinationScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final Debouncer _debouncer = Debouncer();
  final MapController _mapController = MapController();

  List<PlaceItem> _results = [];
  bool _isLoading = false;
  String _lastQuery = '';

  // Lokasi yang sedang di-highlight (untuk preview peta bawah)
  PlaceItem? _highlightedPlace;

  // Data lokasi terbaru (sesuai Figma)
  final List<PlaceItem> _recentPlaces = [
    PlaceItem(id: 'r1', title: 'Universitas Malikussaleh', subtitle: 'Lhokseumawe, Aceh', latitude: 5.1801, longitude: 97.1424),
    PlaceItem(id: 'r2', title: 'Terminal Lhokseumawe', subtitle: 'Jl. Pelabuhan', latitude: 5.1812, longitude: 97.1445),
    PlaceItem(id: 'r3', title: 'Mall Lhokseumawe', subtitle: 'Jl. Medan-Banda Aceh', latitude: 5.1825, longitude: 97.1472),
    PlaceItem(id: 'r4', title: 'Kampus Reulet UNIMAL', subtitle: 'Jl. Iskandar Muda', latitude: 5.1890, longitude: 97.1210),
    PlaceItem(id: 'r5', title: 'Ayam Celup', subtitle: 'Jl. Iskandar Muda', latitude: 5.1795, longitude: 97.1400),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _debouncer.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _centerMapOn(PlaceItem? place) {
    if (place == null || place.latitude == null || place.longitude == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        _mapController.move(
          LatLng(place.latitude!, place.longitude!),
          15,
        );
      } catch (_) {
        // Map widget might not be attached on the very first frame.
      }
    });
  }

  /// REALTIME: dipanggil setiap user mengetik
  void _onQueryChanged(String query) {
    if (query == _lastQuery) return;
    _lastQuery = query;
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _isLoading = false;
        _highlightedPlace = null;
      });
      return;
    }
    setState(() => _isLoading = true);
    _debouncer.run(() async {
      final results = await DestinationSearchService.searchPlaces(query);
      if (mounted && _lastQuery == query) {
        setState(() {
          _results = results;
          _isLoading = false;
          // Otomatis highlight hasil pertama untuk preview peta
          if (results.isNotEmpty) {
            _highlightedPlace = results.first;
          }
        });
        _centerMapOn(_highlightedPlace);
      }
    });
  }

  Future<void> _onSubmitted(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    if (!widget.confirmOnSelect && _highlightedPlace != null) {
      _confirmSelection();
      return;
    }

    setState(() => _isLoading = true);
    final results = await DestinationSearchService.searchPlaces(trimmed);
    if (!mounted) return;

    final chosen = results.isNotEmpty
        ? results.first
        : PlaceItem(
            id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
            title: trimmed,
            subtitle: 'Lhokseumawe, Aceh',
            latitude: 5.1805,
            longitude: 97.1510,
          );
    setState(() {
      _results = results;
      _isLoading = false;
      _highlightedPlace = chosen;
    });
    if (widget.confirmOnSelect) {
      _confirmSelection();
      return;
    }
    _centerMapOn(chosen);
  }

  /// Ketika user tap salah satu lokasi → highlight di peta,
  /// atau langsung lanjut ke perjalanan bila confirmOnSelect aktif.
  void _onTapPlace(PlaceItem place) {
    if (widget.confirmOnSelect) {
      _highlightedPlace = place;
      _confirmSelection();
      return;
    }
    setState(() {
      _highlightedPlace = place;
    });
    _centerMapOn(place);
  }

  /// Ketika user tekan "Gunakan lokasi ini" → kembali ke home
  void _confirmSelection() {
    if (_highlightedPlace == null) return;
    Navigator.pop(context, {
      'id': _highlightedPlace!.id,
      'title': _highlightedPlace!.title,
      'address': _highlightedPlace!.subtitle.isNotEmpty
          ? _highlightedPlace!.subtitle
          : _highlightedPlace!.title,
      'latitude': _highlightedPlace!.latitude ?? 0.0,
      'longitude': _highlightedPlace!.longitude ?? 0.0,
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasInput = _controller.text.isNotEmpty;
    final displayList = hasInput ? _results : _recentPlaces;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ═══════════════════════════════════════
          // HEADER NAVY (sesuai Figma)
          // ═══════════════════════════════════════
          Container(
            padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
            decoration: const BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Column(
              children: [
                // Title bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),

                // Search bar (sesuai Figma: putih, rounded, ikon search)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      onChanged: _onQueryChanged,
                      onSubmitted: _onSubmitted,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(fontSize: 14, color: Colors.black87),
                      decoration: InputDecoration(
                        hintText: widget.searchHint,
                        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                        prefixIcon: Icon(Icons.search, color: Colors.grey.shade400, size: 22),
                        suffixIcon: hasInput
                            ? IconButton(
                                icon: Icon(Icons.close, color: Colors.grey.shade500, size: 20),
                                onPressed: () {
                                  _controller.clear();
                                  _onQueryChanged('');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Loading bar
          if (_isLoading)
            LinearProgressIndicator(
              minHeight: 2.5,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.accentBlue),
            ),

          // ═══════════════════════════════════════
          // SECTION: LOKASI TERBARU / HASIL PENCARIAN
          // ═══════════════════════════════════════
          Expanded(
            child: Column(
              children: [
                // Header section
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      hasInput ? 'Hasil pencarian' : 'Lokasi terbaru',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ),

                // List lokasi
                Expanded(
                  child: displayList.isEmpty && hasInput && !_isLoading
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.location_off_outlined,
                                  size: 48, color: Colors.grey.shade300),
                              const SizedBox(height: 10),
                              Text('Lokasi tidak ditemukan',
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade500)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.zero,
                          itemCount: displayList.length,
                          itemBuilder: (context, index) {
                            final item = displayList[index];
                            final isHighlighted =
                                _highlightedPlace?.id == item.id;

                            return InkWell(
                              onTap: () => _onTapPlace(item),
                              child: Container(
                                color: isHighlighted
                                    ? AppColors.accentBlue.withValues(alpha: 0.06)
                                    : null,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 12),
                                child: Row(
                                  children: [
                                    // Ikon pin (sesuai Figma: lingkaran navy + pin)
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: isHighlighted
                                            ? AppColors.accentBlue
                                                .withValues(alpha: 0.15)
                                            : AppColors.primaryDark
                                                .withValues(alpha: 0.08),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.location_on,
                                        color: isHighlighted
                                            ? AppColors.accentBlue
                                            : AppColors.primaryDark,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    // Nama & alamat
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: isHighlighted
                                                  ? AppColors.primaryDark
                                                  : Colors.black87,
                                            ),
                                          ),
                                          if (item.subtitle.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              item.subtitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade500,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    // Panah > (sesuai Figma)
                                    Icon(Icons.chevron_right,
                                        color: Colors.grey.shade400, size: 22),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),

                // ═══════════════════════════════════════
                // MAP PREVIEW + TOMBOL "Gunakan lokasi ini"
                // (sesuai Figma: peta kecil di bawah + pin + button)
                // ═══════════════════════════════════════
                if (_highlightedPlace != null)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        if (_highlightedPlace!.latitude != null &&
                            _highlightedPlace!.longitude != null)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.confirmOnSelect ? _confirmSelection : null,
                            child: SizedBox(
                            height: 150,
                            child: Stack(
                              children: [
                                FlutterMap(
                                  mapController: _mapController,
                                  options: MapOptions(
                                    initialCenter: LatLng(
                                      _highlightedPlace!.latitude!,
                                      _highlightedPlace!.longitude!,
                                    ),
                                    initialZoom: 15,
                                    interactionOptions:
                                        const InteractionOptions(
                                      flags: InteractiveFlag.none,
                                    ),
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate:
                                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName:
                                          'com.kuygo.kuygo_passenger',
                                    ),
                                    MarkerLayer(
                                      markers: [
                                        Marker(
                                          point: LatLng(
                                            _highlightedPlace!.latitude!,
                                            _highlightedPlace!.longitude!,
                                          ),
                                          width: 40,
                                          height: 40,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryDark,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                  color: Colors.white,
                                                  width: 2.5),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.3),
                                                  blurRadius: 6,
                                                ),
                                              ],
                                            ),
                                            child: const Icon(
                                              Icons.location_on,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                // Label lokasi di peta (sesuai Figma)
                                Positioned(
                                  bottom: 10,
                                  left: 12,
                                  right: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.95),
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.1),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.location_on,
                                            color: AppColors.accentBlue,
                                            size: 18),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                _highlightedPlace!.title,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.primaryDark,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                _highlightedPlace!.subtitle,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade600,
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
                                ),
                              ],
                            ),
                          ),
                          ),

                        // Tombol "Gunakan lokasi ini" (sesuai Figma: rounded, biru)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                          child: SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: _confirmSelection,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accentBlue,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 0,
                              ),
                              child: Text(
                                widget.confirmLabel,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
