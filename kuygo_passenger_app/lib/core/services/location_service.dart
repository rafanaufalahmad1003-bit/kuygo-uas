import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

enum LocationStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

class LocationResult {
  final LocationStatus status;
  final LatLng? coords;
  final String? address;

  const LocationResult(this.status, {this.coords, this.address});

  bool get isSuccess => status == LocationStatus.success && coords != null;
}

class LocationService {
  // Koordinat Default UNIMAL Bukit Indah, Lhokseumawe (Fallback bila GPS mati/ditolak)
  static const LatLng defaultUnimalLocation = LatLng(5.1801, 97.1424);
  static const String defaultAddress = 'Kampus Bukit Indah UNIMAL, Blang Pulo';
  static const String defaultTitle = 'Kampus Bukit Indah UNIMAL';

  /// Minta izin lokasi lalu baca posisi GPS perangkat saat ini.
  ///
  /// Status selain [LocationStatus.success] berarti pemanggil perlu
  /// menampilkan prompt "Aktifkan Lokasi" dan memakai lokasi default.
  static Future<LocationResult> requestCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('[KuyGo GPS] Layanan lokasi (GPS) nonaktif');
        return const LocationResult(LocationStatus.serviceDisabled);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        debugPrint('[KuyGo GPS] Izin lokasi ditolak');
        return const LocationResult(LocationStatus.permissionDenied);
      }
      if (permission == LocationPermission.deniedForever) {
        debugPrint('[KuyGo GPS] Izin lokasi ditolak permanen');
        return const LocationResult(LocationStatus.permissionDeniedForever);
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final coords = LatLng(position.latitude, position.longitude);
      debugPrint(
        '[KuyGo GPS] Lokasi perangkat: ${coords.latitude}, ${coords.longitude}',
      );

      final address = await reverseGeocodeAddress(coords);
      return LocationResult(
        LocationStatus.success,
        coords: coords,
        address: address,
      );
    } catch (e) {
      debugPrint('[KuyGo GPS] Gagal membaca lokasi: $e');
      return const LocationResult(LocationStatus.error);
    }
  }

  static final geo.Geocoding _geocoder = geo.Geocoding();

  /// Ubah koordinat menjadi alamat singkat, null bila layanan geocoder gagal.
  static Future<String?> reverseGeocodeAddress(LatLng coords) async {
    try {
      final placemarks = await _geocoder.placemarkFromCoordinates(
        coords.latitude,
        coords.longitude,
      );
      if (placemarks.isEmpty) return null;
      final p = placemarks.first;
      final parts = <String>[
        p.street ?? '',
        p.subLocality ?? '',
        p.locality ?? p.subAdministrativeArea ?? '',
        p.administrativeArea ?? '',
      ]
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final unique = <String>[];
      for (final part in parts) {
        if (!unique.any((u) => u.toLowerCase() == part.toLowerCase())) {
          unique.add(part);
        }
      }
      if (unique.isEmpty) return null;
      return unique.take(3).join(', ');
    } catch (e) {
      debugPrint('[KuyGo GPS] Reverse geocode gagal: $e');
      return null;
    }
  }

  static String formatCoords(LatLng coords) =>
      '${coords.latitude.toStringAsFixed(5)}, ${coords.longitude.toStringAsFixed(5)}';

  static Future<bool> openLocationSettings() =>
      Geolocator.openLocationSettings();

  static Future<bool> openAppSettings() => Geolocator.openAppSettings();

  /// Cek apakah pengguna saat ini menggunakan lokasi GPS nyata atau fallback UNIMAL
  static bool isRealGps(LatLng location) {
    return (location.latitude - defaultUnimalLocation.latitude).abs() > 0.0001 ||
        (location.longitude - defaultUnimalLocation.longitude).abs() > 0.0001;
  }
}
