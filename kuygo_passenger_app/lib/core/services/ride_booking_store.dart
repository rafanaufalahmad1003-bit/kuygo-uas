import 'package:latlong2/latlong.dart';

/// Menyimpan rute penjemputan, tujuan, jenis layanan, dan tarif yang sedang
/// dipesan penumpang agar konsisten di seluruh alur perjalanan.
class RideBookingStore {
  RideBookingStore._();
  static final RideBookingStore instance = RideBookingStore._();

  String pickupTitle = 'Kampus Bukit Indah UNIMAL';
  String pickupAddress = 'Kampus Bukit Indah UNIMAL, Blang Pulo';
  LatLng pickupCoords = const LatLng(5.1801, 97.1424);

  String destinationTitle = 'Suzuya Mall Lhokseumawe';
  String destinationAddress = 'Jl. Samudera No.1, Banda Sakti, Kota Lhokseumawe';
  LatLng destinationCoords = const LatLng(5.1805, 97.1510);

  String rideType = 'KuyRide Motor';
  String fareText = 'Rp 14.000';

  /// ID & kode order dari backend MySQL setelah pesanan dibuat.
  int? orderId;
  String? orderCode;

  /// ID dokumen order real-time di Firestore (`orders/{firestoreOrderId}`).
  String? firestoreOrderId;

  /// Status & metode pembayaran order aktif (dipilih setelah dapat driver).
  String? selectedPaymentId;
  String? selectedPaymentName;
  String paymentStatus = 'unpaid'; // unpaid | pending_cash | paid

  /// Data driver yang menerima order (diperbarui real-time dari Firestore).
  String? driverUid;
  String driverName = 'Ahmad Rizky';
  String driverPhone = '081263038827';
  String vehicleInfo = 'Honda Vario 150';
  String plateNumber = 'BL 4567 KY';

  String get routeLabel => '$pickupTitle ➔ $destinationTitle';

  void clearOrder() {
    orderId = null;
    orderCode = null;
    firestoreOrderId = null;
    selectedPaymentId = null;
    selectedPaymentName = null;
    paymentStatus = 'unpaid';
    driverUid = null;
    driverName = 'Ahmad Rizky';
    driverPhone = '081263038827';
    vehicleInfo = 'Honda Vario 150';
    plateNumber = 'BL 4567 KY';
  }

  void setPaymentSelection({
    required String methodId,
    required String methodName,
    required String status,
  }) {
    selectedPaymentId = methodId;
    selectedPaymentName = methodName;
    paymentStatus = status;
  }

  void setAssignedDriver({
    String? uid,
    String? name,
    String? phone,
    String? vehicle,
    String? plate,
  }) {
    if (uid != null && uid.trim().isNotEmpty) driverUid = uid.trim();
    if (name != null && name.trim().isNotEmpty) driverName = name.trim();
    if (phone != null && phone.trim().isNotEmpty) driverPhone = phone.trim();
    if (vehicle != null && vehicle.trim().isNotEmpty) {
      vehicleInfo = vehicle.trim();
    }
    if (plate != null && plate.trim().isNotEmpty) plateNumber = plate.trim();
  }

  void setPickup({
    required String title,
    required String address,
    double? latitude,
    double? longitude,
  }) {
    pickupTitle = title;
    pickupAddress = address.isNotEmpty ? address : title;
    if (latitude != null &&
        longitude != null &&
        (latitude != 0.0 || longitude != 0.0)) {
      pickupCoords = LatLng(latitude, longitude);
    }
  }

  void setDestination({
    required String title,
    String address = '',
    double? latitude,
    double? longitude,
  }) {
    destinationTitle = title;
    destinationAddress = address.isNotEmpty ? address : title;
    if (latitude != null &&
        longitude != null &&
        (latitude != 0.0 || longitude != 0.0)) {
      destinationCoords = LatLng(latitude, longitude);
    } else {
      destinationCoords = const LatLng(5.1805, 97.1510);
    }
  }

  void setDestinationFromArg(Object? arg) {
    if (arg is Map<String, dynamic>) {
      final title = arg['title'];
      if (title is String && title.trim().isNotEmpty) {
        final lat = arg['latitude'];
        final lng = arg['longitude'];
        setDestination(
          title: title.trim(),
          address: (arg['address'] as String?) ?? '',
          latitude: lat is num ? lat.toDouble() : null,
          longitude: lng is num ? lng.toDouble() : null,
        );
      }
      final pTitle = arg['pickupTitle'];
      if (pTitle is String && pTitle.trim().isNotEmpty) {
        final pLat = arg['pickupLatitude'];
        final pLng = arg['pickupLongitude'];
        setPickup(
          title: pTitle.trim(),
          address: (arg['pickupAddress'] as String?) ?? pTitle.trim(),
          latitude: pLat is num ? pLat.toDouble() : null,
          longitude: pLng is num ? pLng.toDouble() : null,
        );
      }
    } else if (arg is String && arg.trim().isNotEmpty) {
      setDestination(title: arg.trim());
    }
  }

  void setRideSelection({
    required String rideTitle,
    required String price,
  }) {
    rideType = rideTitle;
    fareText = price;
  }

  /// Ubah rute aktif untuk pengiriman tanpa mengubah koordinat perjalanan.
  void setShipmentRoute({
    required String origin,
    required String destination,
  }) {
    pickupTitle = origin;
    pickupAddress = origin;
    destinationTitle = destination;
    destinationAddress = destination;
  }

  double get distanceKm {
    final meters = const Distance().as(
      LengthUnit.Meter,
      pickupCoords,
      destinationCoords,
    );
    final km = meters / 1000.0;
    return km < 0.5 ? 2.4 : km;
  }

  int get estimatedMinutes {
    final mins = (distanceKm * 3.2).round();
    return mins < 5 ? 5 : mins;
  }
}
