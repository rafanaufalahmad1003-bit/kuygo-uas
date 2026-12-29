import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'firebase_service.dart';

/// Hasil operasi API yang aman dikonsumsi UI (tidak pernah melempar error).
class ApiResult<T> {
  final bool success;
  final T? data;
  final String? errorMessage;

  const ApiResult({required this.success, this.data, this.errorMessage});

  factory ApiResult.ok(T data) => ApiResult(success: true, data: data);
  factory ApiResult.fail(String message) =>
      ApiResult(success: false, errorMessage: message);
}

/// Klien REST API backend Laravel KuyGo (MySQL/MariaDB).
///
/// Base URL dapat diubah lewat `--dart-define=API_BASE_URL=...` dan API key
/// lewat `--dart-define=API_KEY=...`. Default mengarah ke `10.0.2.2:8000`
/// (host PC dari Android Emulator) dengan token dev backend.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://kuygo-backend-production.up.railway.app/api',
  );
  static const String apiKey = String.fromEnvironment(
    'API_KEY',
    defaultValue: 'kuygo-dev-token-2026',
  );
  static const Duration _timeout = Duration(seconds: 8);

  String? _passengerEmail;
  int? _passengerId;
  final Map<String, int> _driverIdsByEmail = {};

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'X-API-KEY': apiKey,
      };

  Future<Map<String, dynamic>?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final client = http.Client();
    try {
      Uri uri = Uri.parse('$baseUrl$path');
      if (query != null && query.isNotEmpty) {
        uri = uri.replace(queryParameters: query);
      }
      final request = http.Request(method, uri)..headers.addAll(_headers);
      if (body != null) {
        request.body = jsonEncode(body);
      }
      final streamed = await client.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint(
          '[KuyGo API] $method $path -> ${response.statusCode}: ${response.body}',
        );
        return null;
      }
      if (response.body.isEmpty) return const {};
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (e) {
      debugPrint('[KuyGo API] $method $path gagal: $e');
      return null;
    } finally {
      client.close();
    }
  }

  /// Ubah teks tarif seperti "Rp 14.000" menjadi angka 14000.
  static int parseFare(String fareText) {
    final digits = fareText.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  // ── Penumpang ──

  /// Cari penumpang di backend berdasarkan email; buat baru bila belum ada.
  Future<int?> ensurePassenger({
    String? name,
    String? email,
    String? phone,
    String? authProvider,
  }) async {
    final user = FirebaseService.instance.currentUser;
    final resolvedEmail = (email ?? user?.email ?? '').trim();
    if (resolvedEmail.isEmpty) return null;

    if (_passengerEmail == resolvedEmail && _passengerId != null) {
      return _passengerId;
    }

    var resolvedName = (name ?? user?.displayName ?? '').trim();
    if (resolvedName.isEmpty) {
      resolvedName = resolvedEmail.split('@').first;
    }
    final resolvedPhone = (phone ?? user?.phoneNumber ?? '').trim();
    final isGoogle =
        user?.providerData.any((p) => p.providerId == 'google.com') ?? false;
    final provider = authProvider ?? (isGoogle ? 'google' : 'email');

    int? foundId;
    final search = await _send(
      'GET',
      '/passengers',
      query: {'q': resolvedEmail},
    );
    final list = search?['data'];
    if (list is List) {
      for (final item in list) {
        if (item is Map<String, dynamic> &&
            ((item['email'] as String?) ?? '').toLowerCase() ==
                resolvedEmail.toLowerCase()) {
          foundId = (item['id'] as num?)?.toInt();
          break;
        }
      }
    }

    if (foundId == null) {
      final created = await _send('POST', '/passengers', body: {
        'name': resolvedName,
        'email': resolvedEmail,
        'phone': resolvedPhone,
        'auth_provider': provider,
        'status': 'active',
      });
      final data = created?['data'];
      if (data is Map<String, dynamic>) {
        foundId = (data['id'] as num?)?.toInt();
      }
    }

    if (foundId != null) {
      _passengerEmail = resolvedEmail;
      _passengerId = foundId;
    }
    return foundId;
  }

  // ── Pesanan ──

  Future<ApiResult<Map<String, dynamic>>> createOrder({
    required String pickup,
    required String destination,
    required String rideType,
    required String fareText,
    required double distanceKm,
    required int durationMinutes,
    required String paymentMethod,
  }) async {
    final passengerId = await ensurePassenger();
    if (passengerId == null) {
      return ApiResult.fail('Data penumpang belum tersinkron ke server');
    }
    final res = await _send('POST', '/orders', body: {
      'passenger_id': passengerId,
      'pickup_address': pickup,
      'destination_address': destination,
      'ride_type': rideType,
      'distance_km': double.parse(distanceKm.toStringAsFixed(2)),
      'duration_minutes': durationMinutes,
      'fare': parseFare(fareText),
      'payment_method': paymentMethod,
      'payment_status': 'unpaid',
      'status': 'pending',
    });
    final data = res?['data'];
    if (data is Map<String, dynamic>) {
      return ApiResult.ok(data);
    }
    return ApiResult.fail('Gagal membuat pesanan di server');
  }

  Future<bool> updateOrderStatus(
    int orderId,
    String status, {
    int? driverId,
  }) async {
    final res = await _send('PATCH', '/orders/$orderId', body: {
      'status': status,
      if (driverId != null) 'driver_id': driverId,
    });
    return res != null && res['success'] == true;
  }

  /// Tandai order diterima driver yang cocok dengan plat nomor kendaraan.
  Future<bool> acceptOrderWithDriver({
    required int orderId,
    required String plateNumber,
  }) async {
    int? driverId;
    final search = await _send(
      'GET',
      '/drivers',
      query: {'q': plateNumber},
    );
    final list = search?['data'];
    if (list is List) {
      final normalized = plateNumber.replaceAll(' ', '').toUpperCase();
      for (final item in list) {
        if (item is Map<String, dynamic> &&
            ((item['plate_number'] as String?) ?? '')
                    .replaceAll(' ', '')
                    .toUpperCase() ==
                normalized) {
          driverId = (item['id'] as num?)?.toInt();
          break;
        }
      }
    }
    return updateOrderStatus(orderId, 'accepted', driverId: driverId);
  }

  /// Tandai order sudah dibayar (backend otomatis mencatat tabel payments).
  Future<bool> payOrder({
    required int orderId,
    required String paymentMethod,
  }) async {
    final res = await _send('PATCH', '/orders/$orderId', body: {
      'payment_method': paymentMethod,
      'payment_status': 'paid',
    });
    return res != null && res['success'] == true;
  }

  /// Minta transaksi Midtrans Snap untuk sebuah order.
  ///
  /// Respons data berisi `simulated` (true bila server belum dikonfigurasi
  /// Midtrans sehingga pembayaran langsung ditandai lunas), `token`, dan
  /// `redirect_url` untuk dibuka di WebView.
  Future<ApiResult<Map<String, dynamic>>> requestSnapPayment({
    required int orderId,
    required String paymentMethod,
  }) async {
    final res = await _send(
      'POST',
      '/orders/$orderId/payments/snap',
      body: {'method': paymentMethod},
    );
    final data = res?['data'];
    if (res != null && res['success'] == true && data is Map<String, dynamic>) {
      return ApiResult.ok(data);
    }
    return ApiResult.fail(
      (res?['message'] as String?) ?? 'Gagal memulai pembayaran',
    );
  }

  /// Minta backend mengecek status transaksi Midtrans langsung ke API
  /// (pengganti webhook saat backend berjalan di lokal).
  Future<Map<String, dynamic>?> syncPaymentStatus(int orderId) async {
    final res = await _send('POST', '/orders/$orderId/payments/sync');
    final data = res?['data'];
    final order = data is Map<String, dynamic> ? data['order'] : null;
    return order is Map<String, dynamic> ? order : null;
  }

  Future<Map<String, dynamic>?> fetchOrder(int orderId) async {
    final res = await _send('GET', '/orders/$orderId');
    final data = res?['data'];
    return data is Map<String, dynamic> ? data : null;
  }

  // ── Ekspedisi (RajaOngkir) ──

  Future<ApiResult<Map<String, dynamic>>> shippingRates({
    required String origin,
    required String destination,
    required int weight,
    String? courier,
  }) async {
    final res = await _send('POST', '/shipping/rates', body: {
      'origin': origin,
      'destination': destination,
      'weight': weight,
      if (courier != null && courier.isNotEmpty) 'courier': courier,
    });
    final data = res?['data'];
    if (res != null && res['success'] == true && data is Map<String, dynamic>) {
      return ApiResult.ok(data);
    }
    return ApiResult.fail(
      (res?['message'] as String?) ?? 'Gagal menghitung ongkos kirim',
    );
  }

  // ── Peta (Google Maps Platform) ──

  Future<ApiResult<List<Map<String, dynamic>>>> searchPlaces(String query) async {
    if (query.trim().isEmpty) return ApiResult.ok(const []);
    final res = await _send('GET', '/maps/places', query: {'q': query.trim()});
    final data = res?['data'];
    final places = data is Map<String, dynamic> ? data['places'] : null;
    if (res != null && res['success'] == true && places is List) {
      return ApiResult.ok(places.whereType<Map<String, dynamic>>().toList());
    }
    return ApiResult.fail('Pencarian tempat gagal');
  }

  Future<ApiResult<Map<String, dynamic>>> fetchDirections({
    required double originLat,
    required double originLng,
    required double destinationLat,
    required double destinationLng,
  }) async {
    final res = await _send('GET', '/maps/directions', query: {
      'origin_lat': '$originLat',
      'origin_lng': '$originLng',
      'destination_lat': '$destinationLat',
      'destination_lng': '$destinationLng',
    });
    final data = res?['data'];
    if (res != null && res['success'] == true && data is Map<String, dynamic>) {
      return ApiResult.ok(data);
    }
    return ApiResult.fail('Gagal memuat rute');
  }

  Future<ApiResult<List<Map<String, dynamic>>>> fetchPassengerOrders() async {
    final passengerId = await ensurePassenger();
    if (passengerId == null) {
      return ApiResult.fail('Tidak dapat terhubung ke server');
    }
    final res = await _send(
      'GET',
      '/orders',
      query: {'passenger_id': '$passengerId'},
    );
    final raw = res?['data'];
    if (raw is List) {
      return ApiResult.ok(raw.whereType<Map<String, dynamic>>().toList());
    }
    return ApiResult.fail('Gagal memuat riwayat perjalanan');
  }

  // ── Driver ──

  int? _matchDriverId(dynamic list, String email) {
    if (list is! List) return null;
    final normalized = email.trim().toLowerCase();
    for (final item in list) {
      if (item is Map<String, dynamic> &&
          ((item['email'] as String?) ?? '').toLowerCase() == normalized) {
        return (item['id'] as num?)?.toInt();
      }
    }
    return null;
  }

  Future<int?> _findDriverId(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final cached = _driverIdsByEmail[normalized];
    if (cached != null) return cached;
    final search = await _send(
      'GET',
      '/drivers',
      query: {'q': email.trim()},
    );
    final id = _matchDriverId(search?['data'], email);
    if (id != null) _driverIdsByEmail[normalized] = id;
    return id;
  }

  /// Sinkronkan data driver ke backend (buat baru atau perbarui).
  ///
  /// [lookupEmail] dipakai untuk mencari data lama bila email diubah.
  Future<int?> syncDriver({
    required String name,
    required String email,
    required String phone,
    required String address,
    required String birthDate,
    required String vehicleCategory,
    required String vehicleBrand,
    required String plateNumber,
    required String stnkNumber,
    required String simNumber,
    String? vehiclePhotoUrl,
    String? stnkPhotoUrl,
    String? simPhotoUrl,
    bool? isOnline,
    String? lookupEmail,
  }) async {
    final trimmedEmail = email.trim();
    final normalized = trimmedEmail.toLowerCase();
    if (normalized.isEmpty) return null;

    int? driverId = await _findDriverId(lookupEmail ?? trimmedEmail);
    if (driverId == null &&
        lookupEmail != null &&
        lookupEmail.trim().toLowerCase() != normalized) {
      driverId = await _findDriverId(trimmedEmail);
    }

    final payload = <String, dynamic>{
      'name': name.trim(),
      'email': trimmedEmail,
      'phone': phone.trim(),
      'address': address.trim(),
      'birth_date': birthDate,
      'vehicle_category': vehicleCategory,
      'vehicle_brand': vehicleBrand.trim(),
      'plate_number': plateNumber.trim().toUpperCase(),
      'stnk_number': stnkNumber.trim().toUpperCase(),
      'sim_number': simNumber.trim(),
      if (vehiclePhotoUrl != null) 'vehicle_photo_url': vehiclePhotoUrl,
      if (stnkPhotoUrl != null) 'stnk_photo_url': stnkPhotoUrl,
      if (simPhotoUrl != null) 'sim_photo_url': simPhotoUrl,
      if (isOnline != null) 'is_online': isOnline,
    };

    Map<String, dynamic>? res;
    if (driverId != null) {
      res = await _send('PATCH', '/drivers/$driverId', body: payload);
    } else {
      payload['status'] = 'pending';
      res = await _send('POST', '/drivers', body: payload);
    }

    final data = res?['data'];
    if (data is Map<String, dynamic>) {
      driverId = (data['id'] as num?)?.toInt() ?? driverId;
      if (driverId != null) {
        if (lookupEmail != null) {
          _driverIdsByEmail.remove(lookupEmail.trim().toLowerCase());
        }
        _driverIdsByEmail[normalized] = driverId;
      }
    }
    return driverId;
  }

  // ── Dokumen Driver ──

  /// Unggah foto dokumen driver (vehicle/stnk/sim) ke backend.
  /// Mengembalikan URL relatif `/storage/...` atau null bila gagal.
  Future<String?> uploadDriverDocument({
    required String docType,
    required Uint8List bytes,
    String extension = 'jpg',
  }) async {
    final client = http.Client();
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/driver-documents'),
      )
        ..headers.addAll({
          'Accept': 'application/json',
          'X-API-KEY': apiKey,
        })
        ..fields['type'] = docType
        ..files.add(http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: '$docType.$extension',
          contentType: MediaType('image', extension == 'jpg' ? 'jpeg' : extension),
        ));
      final streamed =
          await client.send(request).timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint(
          '[KuyGo API] POST /driver-documents -> ${response.statusCode}: ${response.body}',
        );
        return null;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final data = decoded['data'];
        if (data is Map<String, dynamic>) {
          return data['url'] as String?;
        }
      }
    } catch (e) {
      debugPrint('[KuyGo API] POST /driver-documents gagal: $e');
    } finally {
      client.close();
    }
    return null;
  }

  // ── Notifikasi Push (FCM) ──

  /// Daftarkan token FCM perangkat ke backend agar bisa dikirimi push.
  Future<bool> registerDeviceToken({
    required String token,
    required String role,
    String? platform,
    String? email,
  }) async {
    final res = await _send('POST', '/device-tokens', body: {
      'token': token,
      'role': role,
      'platform': platform ?? 'android',
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
    });
    return res != null && res['success'] == true;
  }

  Future<bool> setDriverOnline({
    required String email,
    required bool isOnline,
    double? latitude,
    double? longitude,
  }) async {
    final driverId = await _findDriverId(email);
    if (driverId == null) return false;
    final res = await _send(
      'PATCH',
      '/drivers/$driverId',
      body: {
        'is_online': isOnline,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return res != null && res['success'] == true;
  }

  /// Sinkronkan status perjalanan/pembayaran dari Driver ke MySQL Admin berdasarkan order_code.
  Future<bool> syncOrderByCode({
    required String orderCode,
    required String status,
    String? driverEmail,
    String? paymentMethod,
    String? paymentStatus,
  }) async {
    final code = orderCode.trim();
    if (code.isEmpty) return false;
    final search = await _send('GET', '/orders', query: {'q': code});
    final list = search?['data'];
    int? orderId;
    if (list is List) {
      for (final item in list) {
        if (item is Map<String, dynamic> &&
            ((item['order_code'] as String?) ?? '').toUpperCase() ==
                code.toUpperCase()) {
          orderId = (item['id'] as num?)?.toInt();
          break;
        }
      }
    }
    if (orderId == null) return false;
    final driverId =
        driverEmail != null ? await _findDriverId(driverEmail) : null;
    final res = await _send('PATCH', '/orders/$orderId', body: {
      'status': status,
      if (driverId != null) 'driver_id': driverId,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (paymentStatus != null) 'payment_status': paymentStatus,
    });
    return res != null && res['success'] == true;
  }
}
