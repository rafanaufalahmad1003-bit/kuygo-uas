import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:url_launcher/url_launcher.dart';
import '../core/services/api_service.dart';
import '../core/services/chat_history_store.dart';
import '../core/services/firebase_service.dart';
import '../core/services/location_service.dart';

// ───────── Theme & helpers ─────────
const navy = Color(0xFF0A3A78);
const deep = Color(0xFF0B1F44);
const accent = Color(0xFF2962FF);
const bg = Color(0xFFF4F7FB);
const grey = Color(0xFF7A8499);
const line = Color(0xFFE3E8F0);
const red = Color(0xFFFF5252);

class DriverProfile {
  String name;
  String phone;
  String email;
  String bio;
  String address;
  int birthDay;
  String birthMonth;
  int birthYear;
  String vehicleCategory; // 'Motor' atau 'Mobil'
  String vehicleBrand;
  String plateNumber;
  String stnkNumber;
  String simNumber;
  String vehiclePhotoName;
  String stnkPhotoName;
  String simPhotoName;
  String? photoBase64;
  String? photoUrl;

  DriverProfile({
    this.name = 'Bradpitt Sigma',
    this.phone = '081234567890',
    this.email = 'bradpitt.driver@kuygo.id',
    this.bio = 'Siap antar cepat & aman area UNIMAL Lhokseumawe',
    this.address = 'Jl. Medan - Banda Aceh, Blang Pulo, Lhokseumawe',
    this.birthDay = 15,
    this.birthMonth = 'Mei',
    this.birthYear = 1998,
    this.vehicleCategory = 'Motor',
    this.vehicleBrand = 'Honda Vario 150 (Hitam)',
    this.plateNumber = 'BL 4567 KY',
    this.stnkNumber = '09876543/BL/2026',
    this.simNumber = '1234-5678-9012',
    this.vehiclePhotoName = 'foto_honda_vario_150.jpg',
    this.stnkPhotoName = 'foto_stnk_bl4567ky.jpg',
    this.simPhotoName = 'foto_sim_c_driver.jpg',
    this.photoBase64,
    this.photoUrl,
  });

  ImageProvider? get avatarImage {
    if (photoBase64 != null && photoBase64!.isNotEmpty) {
      try {
        return MemoryImage(base64Decode(photoBase64!));
      } catch (_) {}
    }
    if (photoUrl != null && photoUrl!.isNotEmpty) {
      return NetworkImage(photoUrl!);
    }
    return null;
  }

  String get birthDateFormatted => '$birthDay $birthMonth $birthYear';
  bool get isMotor => vehicleCategory == 'Motor';
  String get vehicleLabel => isMotor ? 'Motor (Honda / Lainnya)' : 'Mobil';
}

final DriverProfile driverProfile = DriverProfile();

String get driverName => driverProfile.name;
set driverName(String value) => driverProfile.name = value;

String rp(int v) =>
    'Rp ${v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
Future<T?> go<T>(BuildContext c, Widget p) =>
    Navigator.push<T>(c, MaterialPageRoute(builder: (_) => p));
void home(BuildContext c) => Navigator.popUntil(c, (r) => r.isFirst);
void toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

class Order {
  final String pickup, pickupCity, dest, destAddr, passenger, phone;
  final double km;
  final int minutes, fare;
  const Order(this.pickup, this.pickupCity, this.dest, this.destAddr,
      this.passenger, this.phone, this.km, this.minutes, this.fare);
}

const kOrder = Order('Universitas Malikussaleh', 'Lhokseumawe, Aceh', 'Ayam Celup',
    'Jl. Iskandar Muda, Lhokseumawe', 'Taki', '+62 813 5676 7890', 2.8, 12, 12000);

// State order aktif saat driver menerima pesanan real-time dari Firestore.
Order activeOrder = kOrder;
String? activeOrderDocId;
String? activeOrderCode;
LatLng activePickupCoords = const LatLng(5.2260, 97.0440);
LatLng activeDestCoords = const LatLng(5.2310, 97.0520);

void runDriverApp() => runApp(const KuyGoDriverApp());

class KuyGoDriverApp extends StatelessWidget {
  const KuyGoDriverApp({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'KuyGo Driver',
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: bg,
          colorScheme: ColorScheme.fromSeed(seedColor: navy),
          textTheme: GoogleFonts.poppinsTextTheme(),
        ),
        home: const SplashPage(),
      );
}

// ───────── Shared widgets ─────────
class Brand extends StatelessWidget {
  final bool light;
  final double size;
  const Brand({super.key, this.light = false, this.size = 40});
  @override
  Widget build(BuildContext c) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: () => Navigator.of(c, rootNavigator: true).maybePop(),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: 'Kuy', style: TextStyle(color: light ? Colors.white : deep)),
            TextSpan(text: 'Go', style: TextStyle(color: light ? Colors.white : accent)),
          ]), style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, height: 1)),
          Text('Driver',
              style: TextStyle(
                  fontSize: size * .5, fontWeight: FontWeight.w600, color: light ? Colors.white : navy)),
        ]),
      );
}

class Header extends StatelessWidget {
  final String title;
  final String? sub;
  final bool back;
  final Widget? trailing;
  const Header(this.title, {super.key, this.sub, this.back = true, this.trailing});
  @override
  Widget build(BuildContext c) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(back ? 8 : 24, MediaQuery.of(c).padding.top + 12, 16, 24),
        decoration: const BoxDecoration(
            color: navy, borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
        child: Row(children: [
          if (back)
            IconButton(
                onPressed: () => Navigator.pop(c),
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20)),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
            if (sub != null)
              Text(sub!, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ])),
          if (trailing != null) trailing!,
        ]),
      );
}

class Box extends StatelessWidget {
  final Widget child;
  final EdgeInsets pad;
  final Color color;
  const Box(this.child, {super.key, this.pad = const EdgeInsets.all(16), this.color = Colors.white});
  @override
  Widget build(BuildContext c) => SizedBox(
        width: double.infinity,
        child: Material(
          color: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: pad, child: child),
        ),
      );
}

class Btn extends StatelessWidget {
  final String t;
  final VoidCallback? onTap;
  final bool outline;
  final bool loading;
  const Btn(this.t, this.onTap,
      {super.key, this.outline = false, this.loading = false});
  @override
  Widget build(BuildContext c) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    const st = TextStyle(fontWeight: FontWeight.w600, fontSize: 16);
    final child = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: outline ? navy : Colors.white,
            ),
          )
        : Text(t, style: st);
    return SizedBox(
        width: double.infinity,
        height: 52,
        child: outline
            ? OutlinedButton(
                style: OutlinedButton.styleFrom(
                    foregroundColor: navy, side: const BorderSide(color: navy), shape: shape),
                onPressed: loading ? null : onTap,
                child: child)
            : ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: navy, foregroundColor: Colors.white, shape: shape),
                onPressed: loading ? null : onTap,
                child: child));
  }
}

class Field extends StatelessWidget {
  final String label, hint;
  final TextEditingController? ctrl;
  final bool obscure;
  final TextInputType? type;
  final String? Function(String?)? validator;
  final int lines;
  final Widget? suffix;
  final TextCapitalization caps;
  const Field(this.label, this.hint,
      {super.key,
      this.ctrl,
      this.obscure = false,
      this.type,
      this.validator,
      this.lines = 1,
      this.suffix,
      this.caps = TextCapitalization.none});
  OutlineInputBorder _b([Color col = line]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: col));
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          TextFormField(
            controller: ctrl,
            obscureText: obscure,
            keyboardType: type,
            validator: validator,
            maxLines: lines,
            textCapitalization: caps,
            decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: grey, fontSize: 14),
                suffixIcon: suffix,
                filled: true,
                fillColor: Colors.white,
                border: _b(),
                enabledBorder: _b(),
                focusedBorder: _b(navy)),
          ),
        ]),
      );
}

class Avatar extends StatelessWidget {
  final String name;
  final double r;
  final ImageProvider? image;
  const Avatar(this.name, {super.key, this.r = 26, this.image});
  @override
  Widget build(BuildContext c) => CircleAvatar(
      radius: r,
      backgroundColor: const Color(0xFFC5D5E8),
      backgroundImage: image,
      child: image != null
          ? null
          : Text(name.isEmpty ? '?' : name[0].toUpperCase(),
              style: TextStyle(color: navy, fontWeight: FontWeight.w700, fontSize: r * .8)));
}

class Kv extends StatelessWidget {
  final String k, v;
  final bool big;
  const Kv(this.k, this.v, {super.key, this.big = false});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: TextStyle(color: big ? deep : grey, fontSize: big ? 18 : 14, fontWeight: big ? FontWeight.w700 : FontWeight.w400)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: TextStyle(color: big ? navy : deep, fontSize: big ? 18 : 14, fontWeight: FontWeight.w600),
            ),
          ),
        ]),
      );
}

class Stat extends StatelessWidget {
  final String label, value;
  const Stat(this.label, this.value, {super.key});
  @override
  Widget build(BuildContext c) => Column(children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: navy)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 12, color: accent, fontWeight: FontWeight.w500)),
      ]);
}

class RouteInfo extends StatelessWidget {
  final String from, to, pickLabel;
  const RouteInfo(this.from, this.to, {super.key, this.pickLabel = 'Jemput'});
  Widget _row(IconData i, Color col, String l, String v) => Row(children: [
        Icon(Icons.location_on, color: col, size: 28),
        const SizedBox(width: 10),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l, style: const TextStyle(fontSize: 12, color: grey)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600, color: deep)),
        ])),
      ]);
  @override
  Widget build(BuildContext c) => Column(children: [
        _row(Icons.location_on, navy, pickLabel, from),
        const SizedBox(height: 10),
        _row(Icons.location_on, red, 'Tujuan', to),
      ]);
}

class PassengerRow extends StatelessWidget {
  const PassengerRow({super.key});
  @override
  Widget build(BuildContext c) => Row(children: [
        Avatar(activeOrder.passenger),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(activeOrder.passenger, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: deep)),
          Text(activeOrder.phone.isEmpty ? '-' : activeOrder.phone, style: const TextStyle(fontSize: 13, color: grey)),
          const Text('1 penumpang', style: TextStyle(fontSize: 12, color: grey)),
        ])),
      ]);
}

class Sheet extends StatelessWidget {
  final List<Widget> children;
  const Sheet(this.children, {super.key});
  @override
  Widget build(BuildContext c) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(c).padding.bottom + 16),
        decoration: const BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );
}

// Peta asli OpenStreetMap + rute jalan asli via OSRM (gratis, tanpa API key)
// + marker posisi GPS driver real-time.
const _pickup = LatLng(5.2260, 97.0440);
const _dest = LatLng(5.2310, 97.0520);

class MapMock extends StatefulWidget {
  final LatLng pickup;
  final LatLng dest;
  const MapMock({
    super.key,
    this.pickup = _pickup,
    this.dest = _dest,
  });

  @override
  State<MapMock> createState() => _MapMockState();
}

class _MapMockState extends State<MapMock> {
  List<LatLng> _routePoints = const [];
  LatLng? _driverPos;
  String? _routeSummary;

  @override
  void initState() {
    super.initState();
    _routePoints = [widget.pickup, widget.dest];
    unawaited(_fetchOsrmRoute());
    unawaited(_fetchDriverGps());
  }

  Future<void> _fetchOsrmRoute() async {
    final p = widget.pickup;
    final d = widget.dest;
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${p.longitude},${p.latitude};${d.longitude},${d.latitude}'
      '?overview=full&geometries=geojson',
    );
    try {
      final res = await http.get(url).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final routes = body['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return;

      final first = routes.first as Map<String, dynamic>;
      final geom = first['geometry'] as Map<String, dynamic>?;
      final coords = geom?['coordinates'] as List<dynamic>?;
      if (coords == null || coords.isEmpty) return;

      final pts = coords
          .whereType<List<dynamic>>()
          .where((c) => c.length >= 2)
          .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
          .toList();
      if (pts.isEmpty || !mounted) return;

      final distM = (first['distance'] as num?)?.toDouble() ?? 0;
      final durS = (first['duration'] as num?)?.toDouble() ?? 0;
      final km = (distM / 1000).toStringAsFixed(1);
      final mins = (durS / 60).ceil().clamp(1, 999);

      setState(() {
        _routePoints = pts;
        _routeSummary = '$km km • $mins mnt';
      });
    } catch (_) {
      // Fallback ke garis lurus bila offline atau timeout.
    }
  }

  Future<void> _fetchDriverGps() async {
    try {
      final res = await LocationService.requestCurrentLocation();
      if (!mounted || !res.isSuccess || res.coords == null) return;
      setState(() => _driverPos = res.coords);
    } catch (_) {
      // Abaikan jika GPS tidak aktif / izin ditolak.
    }
  }

  Marker _pin(LatLng p, Color col) => Marker(
        point: p,
        width: 44,
        height: 44,
        alignment: Alignment.topCenter,
        child: Icon(Icons.location_on, color: col, size: 44),
      );

  Marker _driverMarker(LatLng p) => Marker(
        point: p,
        width: 34,
        height: 34,
        child: Container(
          decoration: BoxDecoration(
            color: accent,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.45),
                blurRadius: 8,
              ),
            ],
          ),
          child: const Icon(
            Icons.navigation_rounded,
            color: Colors.white,
            size: 16,
          ),
        ),
      );

  @override
  Widget build(BuildContext c) => Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: LatLng(
                (widget.pickup.latitude + widget.dest.latitude) / 2,
                (widget.pickup.longitude + widget.dest.longitude) / 2,
              ),
              initialZoom: 15,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.kuygo.kuygo_driver',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _routePoints,
                    strokeWidth: 5,
                    color: accent,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  _pin(widget.pickup, navy),
                  _pin(widget.dest, red),
                  if (_driverPos != null) _driverMarker(_driverPos!),
                ],
              ),
            ],
          ),
          if (_routeSummary != null)
            Positioned(
              left: 12,
              top: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.alt_route_rounded,
                        size: 15, color: accent),
                    const SizedBox(width: 6),
                    Text(
                      _routeSummary!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: deep,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
}

// ───────── Splash ─────────
Future<void> _loadDriverProfileFromFirestore(String? uid) async {
  // Selalu sinkronkan dari akun Firebase Auth aktif dulu agar tidak jatuh ke dummy.
  final user = FirebaseService.instance.currentUser;
  if (user != null) {
    final authName = (user.displayName ?? '').trim();
    final authEmail = (user.email ?? '').trim();
    final authPhone = (user.phoneNumber ?? '').trim();
    if (authName.isNotEmpty) {
      driverProfile.name = authName;
    } else if (authEmail.contains('@')) {
      driverProfile.name = authEmail.split('@').first;
    }
    if (authEmail.isNotEmpty) driverProfile.email = authEmail;
    if (authPhone.isNotEmpty) driverProfile.phone = authPhone;
    if ((user.photoURL ?? '').isNotEmpty) driverProfile.photoUrl = user.photoURL;
  }

  final data = await FirebaseService.instance.getDriverProfile(uid);
  if (data == null) return;
  final birth = data['birthDate'] is Map ? data['birthDate'] as Map : const {};
  final vehicle = data['vehicle'] is Map ? data['vehicle'] as Map : const {};
  final docs = data['documents'] is Map ? data['documents'] as Map : const {};

  if ((data['name'] ?? '').toString().trim().isNotEmpty) {
    driverProfile.name = data['name'].toString().trim();
  }
  if ((data['photoBase64'] ?? '').toString().isNotEmpty) {
    driverProfile.photoBase64 = data['photoBase64'].toString();
  }
  if ((data['photoUrl'] ?? '').toString().isNotEmpty) {
    driverProfile.photoUrl = data['photoUrl'].toString();
  }
  if ((data['email'] ?? '').toString().trim().isNotEmpty) {
    driverProfile.email = data['email'].toString().trim();
  }
  if ((data['phone'] ?? '').toString().trim().isNotEmpty) {
    driverProfile.phone = data['phone'].toString().trim();
  }
  if ((data['bio'] ?? '').toString().isNotEmpty) {
    driverProfile.bio = data['bio'].toString();
  }
  if ((data['address'] ?? '').toString().isNotEmpty) {
    driverProfile.address = data['address'].toString();
  }
  if (birth['day'] is int) driverProfile.birthDay = birth['day'] as int;
  if ((birth['month'] ?? '').toString().isNotEmpty) {
    driverProfile.birthMonth = birth['month'].toString();
  }
  if (birth['year'] is int) driverProfile.birthYear = birth['year'] as int;
  if ((vehicle['category'] ?? '').toString().isNotEmpty) {
    driverProfile.vehicleCategory = vehicle['category'].toString();
  }
  if ((vehicle['brand'] ?? '').toString().isNotEmpty) {
    driverProfile.vehicleBrand = vehicle['brand'].toString();
  }
  if ((vehicle['plateNumber'] ?? '').toString().isNotEmpty) {
    driverProfile.plateNumber = vehicle['plateNumber'].toString();
  }
  if ((vehicle['photoName'] ?? '').toString().isNotEmpty) {
    driverProfile.vehiclePhotoName = vehicle['photoName'].toString();
  }
  if ((docs['stnkNumber'] ?? '').toString().isNotEmpty) {
    driverProfile.stnkNumber = docs['stnkNumber'].toString();
  }
  if ((docs['stnkPhotoName'] ?? '').toString().isNotEmpty) {
    driverProfile.stnkPhotoName = docs['stnkPhotoName'].toString();
  }
  if ((docs['simNumber'] ?? '').toString().isNotEmpty) {
    driverProfile.simNumber = docs['simNumber'].toString();
  }
  if ((docs['simPhotoName'] ?? '').toString().isNotEmpty) {
    driverProfile.simPhotoName = docs['simPhotoName'].toString();
  }
}

class _DriverLogoBadge extends StatelessWidget {
  final double size;
  const _DriverLogoBadge({this.size = 132});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.1,
      child: CustomPaint(painter: _DriverLogoPainter()),
    );
  }
}

class _DriverLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final navyGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF032046), Color(0xFF083978)],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final blueGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF0B4696), Color(0xFF0B5BFF)],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    // Left rounded vertical stem of K
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.30, w * 0.19, h * 0.56),
        Radius.circular(w * 0.095),
      ),
      Paint()..shader = navyGradient,
    );

    // Lower diagonal leg (bright blue)
    final lowerLeg = Path()
      ..moveTo(w * 0.38, h * 0.55)
      ..lineTo(w * 0.54, h * 0.45)
      ..lineTo(w * 0.80, h * 0.77)
      ..quadraticBezierTo(w * 0.84, h * 0.84, w * 0.76, h * 0.88)
      ..quadraticBezierTo(w * 0.68, h * 0.91, w * 0.61, h * 0.83)
      ..close();
    canvas.drawPath(lowerLeg, Paint()..shader = blueGradient);

    // Upper diagonal slash
    final upperLeg = Path()
      ..moveTo(w * 0.16, h * 0.78)
      ..lineTo(w * 0.60, h * 0.36)
      ..quadraticBezierTo(w * 0.67, h * 0.30, w * 0.77, h * 0.30)
      ..lineTo(w * 0.82, h * 0.30)
      ..lineTo(w * 0.33, h * 0.80)
      ..quadraticBezierTo(w * 0.24, h * 0.88, w * 0.16, h * 0.78)
      ..close();
    canvas.drawPath(upperLeg, Paint()..shader = navyGradient);

    // Floating blue location pin above top-right arm
    final pinCx = w * 0.66;
    final pinTop = h * 0.04;
    final pinPath = Path()
      ..moveTo(pinCx, h * 0.31)
      ..cubicTo(pinCx - w * 0.20, h * 0.19, pinCx - w * 0.19, pinTop, pinCx, pinTop)
      ..cubicTo(pinCx + w * 0.19, pinTop, pinCx + w * 0.20, h * 0.19, pinCx, h * 0.31)
      ..close();
    canvas.drawPath(
      pinPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1D74FF), Color(0xFF0A4396)],
        ).createShader(Rect.fromLTWH(pinCx - 26, pinTop, 52, 42)),
    );
    canvas.drawCircle(
      Offset(pinCx, h * 0.145),
      w * 0.064,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DriverCityWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wavePath = Path()
      ..moveTo(0, h * 0.14)
      ..cubicTo(w * 0.22, -h * 0.04, w * 0.42, h * 0.28, w * 0.68, h * 0.16)
      ..cubicTo(w * 0.85, h * 0.08, w * 0.94, h * 0.05, w, h * 0.11)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wavePath, Paint()..color = const Color(0xFF063F8C));
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.14)
        ..cubicTo(w * 0.22, -h * 0.04, w * 0.42, h * 0.28, w * 0.68, h * 0.16)
        ..cubicTo(w * 0.85, h * 0.08, w * 0.94, h * 0.05, w, h * 0.11),
      Paint()
        ..color = const Color(0xFF031D40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final baseY = h * 0.62;
    final backSkyline = Paint()..color = const Color(0xFF91C2F2).withValues(alpha: 0.70);
    final frontSkyline = Paint()..color = const Color(0xFF5C9EE5).withValues(alpha: 0.88);
    const backHeights = [0.16, 0.22, 0.14, 0.26, 0.19, 0.28, 0.17, 0.24, 0.15, 0.27, 0.20, 0.18];
    final bw = w / backHeights.length;
    for (var i = 0; i < backHeights.length; i++) {
      final bh = h * backHeights[i];
      canvas.drawRect(Rect.fromLTWH(i * bw, baseY - bh, bw + 1, bh), backSkyline);
    }
    const frontHeights = [0.12, 0.20, 0.15, 0.23, 0.11, 0.19, 0.25, 0.14, 0.21, 0.16, 0.22, 0.13, 0.18, 0.12];
    final fw = w / frontHeights.length;
    for (var i = 0; i < frontHeights.length; i++) {
      final fh = h * frontHeights[i];
      canvas.drawRect(Rect.fromLTWH(i * fw + 2, baseY - fh, fw - 2, fh), frontSkyline);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _waveSlide;
  late final Animation<double> _titleSlide;
  late final Animation<double> _titleFade;
  late final Animation<double> _roleSlide;
  late final Animation<double> _roleFade;
  late final Animation<double> _scooterProgress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _logoScale = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.30, curve: Curves.easeOutBack)),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.22, curve: Curves.easeOut)),
    );
    _waveSlide = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.20, 0.56, curve: Curves.easeOutCubic)),
    );
    _titleSlide = Tween<double>(begin: 28.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.32, 0.64, curve: Curves.easeOutCubic)),
    );
    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.32, 0.60, curve: Curves.easeOut)),
    );
    _roleSlide = Tween<double>(begin: 24.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.46, 0.78, curve: Curves.easeOutCubic)),
    );
    _roleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.46, 0.74, curve: Curves.easeOut)),
    );
    _scooterProgress = Tween<double>(begin: -0.25, end: 0.52).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.30, 0.96, curve: Curves.easeOutCubic)),
    );

    _controller.forward();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        unawaited(_navigateNext());
      }
    });
  }

  Future<void> _navigateNext() async {
    if (!mounted) return;
    final user = FirebaseService.instance.currentUser;
    if (user != null) {
      final role = await FirebaseService.instance.getAccountRole(user.uid);
      if (!mounted) return;
      if (role == 'passenger') {
        await FirebaseService.instance.signOut();
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
        return;
      }
      await _loadDriverProfileFromFirestore(user.uid);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Shell()));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _speedLine(double width) => Container(
        width: width,
        height: 2.2,
        decoration: BoxDecoration(
          color: const Color(0xFF0B2545).withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(2),
        ),
      );

  @override
  Widget build(BuildContext c) {
    final screen = MediaQuery.of(c).size;
    final waveHeight = screen.height * 0.45;
    return Scaffold(
      backgroundColor: Colors.white,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: -waveHeight * _waveSlide.value,
                height: waveHeight,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final h = constraints.maxHeight;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(child: CustomPaint(painter: _DriverCityWavePainter())),
                        Positioned(
                          left: 0,
                          bottom: h * 0.24,
                          width: w * (0.28 + 0.50 * _controller.value.clamp(0.0, 1.0)),
                          child: Row(
                            children: [
                              Expanded(child: Container(height: 4, color: const Color(0xFF042557))),
                              Container(
                                width: 18,
                                height: 18,
                                decoration: const BoxDecoration(color: Color(0xFF042557), shape: BoxShape.circle),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: (w * _scooterProgress.value) - 52,
                          bottom: h * 0.29,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  _speedLine(22),
                                  const SizedBox(height: 5),
                                  _speedLine(30),
                                  const SizedBox(height: 5),
                                  _speedLine(18),
                                ],
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.delivery_dining_rounded,
                                size: 92,
                                color: const Color(0xFF1F2937),
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.32),
                                    blurRadius: 10,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: screen.height * 0.16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Opacity(
                      opacity: _logoFade.value,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: const _DriverLogoBadge(size: 132),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Opacity(
                          opacity: _titleFade.value,
                          child: Transform.translate(
                            offset: Offset(_titleSlide.value, 0),
                            child: RichText(
                              text: const TextSpan(
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  height: 1.0,
                                  letterSpacing: -0.6,
                                ),
                                children: [
                                  TextSpan(text: 'Kuy', style: TextStyle(color: Color(0xFF03244D))),
                                  TextSpan(text: 'Go', style: TextStyle(color: Color(0xFF0B5BFF))),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Opacity(
                          opacity: _roleFade.value,
                          child: Transform.translate(
                            offset: Offset(-_roleSlide.value, 0),
                            child: const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Text(
                                'Driver',
                                style: TextStyle(
                                  color: Color(0xFF0B3D78),
                                  fontSize: 20,
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ───────── Auth ─────────
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _k = GlobalKey<FormState>();
  final _id = TextEditingController(), _pw = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;
  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  Future<bool> _verifyDriverRole(String? uid) async {
    final role = await FirebaseService.instance.getAccountRole(uid);
    if (role == 'passenger') {
      await FirebaseService.instance.signOut();
      if (mounted) {
        toast(
          context,
          'Akun ini terdaftar sebagai Penumpang. Silakan login di aplikasi KuyGo Passenger.',
        );
      }
      return false;
    }
    await _loadDriverProfileFromFirestore(uid);
    return true;
  }

  Future<void> _handleLogin() async {
    if (!_k.currentState!.validate() || _loading || _googleLoading) return;
    setState(() => _loading = true);
    final res = await FirebaseService.instance.signInWithEmail(
      email: _id.text.trim(),
      password: _pw.text,
    );
    if (!mounted) return;
    if (res.success) {
      final allowed = await _verifyDriverRole(res.uid);
      if (!mounted) return;
      setState(() => _loading = false);
      if (!allowed) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const Shell()),
        (r) => false,
      );
    } else {
      setState(() => _loading = false);
      toast(context, res.errorMessage ?? 'Login driver gagal');
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_loading || _googleLoading) return;
    setState(() => _googleLoading = true);
    final res = await FirebaseService.instance.signInWithGoogle();
    if (!mounted) return;
    if (res.success) {
      final allowed = await _verifyDriverRole(res.uid);
      if (!mounted) return;
      setState(() => _googleLoading = false);
      if (!allowed) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const Shell()),
        (r) => false,
      );
    } else {
      setState(() => _googleLoading = false);
      toast(context, res.errorMessage ?? 'Login Google gagal');
    }
  }

  Future<void> _handleForgotPassword() async {
    final email = _id.text.trim();
    if (!FirebaseService.instance.isInitialized) {
      toast(context, 'Hubungkan Firebase untuk reset password');
      return;
    }
    if (email.isEmpty) {
      toast(context, 'Masukkan email akun driver terlebih dahulu');
      return;
    }
    final res = await FirebaseService.instance.sendPasswordReset(email);
    if (!mounted) return;
    toast(
      context,
      res.success
          ? 'Link reset password dikirim ke $email'
          : (res.errorMessage ?? 'Gagal mengirim reset password'),
    );
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Column(children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, MediaQuery.of(c).padding.top + 28, 24, 36),
            decoration: const BoxDecoration(
                color: navy, borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
            child: const Column(children: [
              Brand(light: true, size: 44),
              SizedBox(height: 4),
              Text('Antar kamu, Lebih Mudah', style: TextStyle(color: Colors.white70)),
            ]),
          ),
          Expanded(
              child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Box(
                Form(
                  key: _k,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Masuk ke akun driver',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: deep)),
                    const SizedBox(height: 20),
                    Field('Email', 'contoh@email.com', ctrl: _id, type: TextInputType.emailAddress, validator: _req),
                    Field('Password', 'Masukkan password', ctrl: _pw, obscure: true, validator: _req),
                    Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                            onPressed: _handleForgotPassword,
                            child: const Text('Lupa password?', style: TextStyle(color: navy)))),
                    const SizedBox(height: 8),
                    Btn('Login', _handleLogin, loading: _loading),
                    const SizedBox(height: 12),
                    Row(children: [
                      const Expanded(child: Divider(color: line)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text('atau', style: TextStyle(color: grey, fontSize: 12)),
                      ),
                      const Expanded(child: Divider(color: line)),
                    ]),
                    const SizedBox(height: 12),
                    Btn('Masuk dengan Google', _handleGoogleLogin,
                        outline: true, loading: _googleLoading),
                    const SizedBox(height: 12),
                    Center(
                        child: Text.rich(TextSpan(children: [
                      const TextSpan(text: 'Belum punya akun? ', style: TextStyle(color: grey)),
                      WidgetSpan(
                          child: GestureDetector(
                              onTap: () => go(c, const RegisterPage()),
                              child: const Text('Daftar', style: TextStyle(color: navy, fontWeight: FontWeight.w600)))),
                    ]))),
                  ]),
                ),
                pad: const EdgeInsets.all(20)),
          )),
        ]),
      );
}

const List<String> _indonesianMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

bool _isValidCalendarDate(int day, String monthName, int year) {
  final monthIndex = _indonesianMonths.indexOf(monthName) + 1;
  if (monthIndex < 1 || monthIndex > 12) return false;
  final date = DateTime(year, monthIndex, day);
  return date.year == year && date.month == monthIndex && date.day == day;
}

String _driverBirthDate(int day, String monthName, int year) {
  final monthIndex = _indonesianMonths.indexOf(monthName) + 1;
  final month = (monthIndex < 1 ? 1 : monthIndex).toString().padLeft(2, '0');
  return '${year.toString().padLeft(4, '0')}-$month-${day.toString().padLeft(2, '0')}';
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _SectionTitle(this.icon, this.title, this.subtitle);

  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: navy.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: navy, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: deep)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: grey)),
            ]),
          ),
        ]),
      );
}

class _BirthDatePicker extends StatelessWidget {
  final int? day;
  final String? month;
  final int? year;
  final ValueChanged<int?> onDayChanged;
  final ValueChanged<String?> onMonthChanged;
  final ValueChanged<int?> onYearChanged;
  final String? errorText;

  const _BirthDatePicker({
    required this.day,
    required this.month,
    required this.year,
    required this.onDayChanged,
    required this.onMonthChanged,
    required this.onYearChanged,
    this.errorText,
  });

  Widget _dropdown<T>({
    required String hint,
    required T? value,
    required List<T> items,
    required String Function(T) labelOf,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: errorText != null ? red : line),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          value: value,
          hint: Text(hint, style: const TextStyle(color: grey, fontSize: 13), overflow: TextOverflow.ellipsis),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: grey, size: 20),
          style: const TextStyle(color: deep, fontSize: 13, fontWeight: FontWeight.w500),
          items: items
              .map((item) => DropdownMenuItem<T>(
                    value: item,
                    child: Text(labelOf(item), overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final days = List<int>.generate(31, (i) => i + 1);
    final years = List<int>.generate(50, (i) => 2008 - i);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Tanggal Lahir', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            flex: 2,
            child: _dropdown<int>(
              hint: 'Tgl',
              value: day,
              items: days,
              labelOf: (v) => v.toString().padLeft(2, '0'),
              onChanged: onDayChanged,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: _dropdown<String>(
              hint: 'Bulan',
              value: month,
              items: _indonesianMonths,
              labelOf: (v) => v,
              onChanged: onMonthChanged,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: _dropdown<int>(
              hint: 'Tahun',
              value: year,
              items: years,
              labelOf: (v) => '$v',
              onChanged: onYearChanged,
            ),
          ),
        ]),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(errorText!, style: const TextStyle(color: red, fontSize: 12)),
          ),
        ],
      ]),
    );
  }
}

class _VehicleTypeSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;
  const _VehicleTypeSelector({required this.selected, required this.onSelected});

  Widget _option(String value, String title, String sub, IconData icon) {
    final active = selected == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => onSelected(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: active ? navy.withValues(alpha: 0.08) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: active ? navy : line, width: active ? 1.8 : 1),
          ),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: active ? navy : bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: active ? Colors.white : grey, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: active ? navy : deep)),
                Text(sub, style: const TextStyle(fontSize: 11, color: grey), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Jenis Kendaraan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          Row(children: [
            _option('Motor', 'Motor', 'Honda / Lainnya', Icons.two_wheeler_rounded),
            const SizedBox(width: 10),
            _option('Mobil', 'Mobil', 'Sedan / MPV', Icons.directions_car_rounded),
          ]),
        ]),
      );
}

class _PickedDocument {
  final Uint8List bytes;
  final String name;
  const _PickedDocument({required this.bytes, required this.name});
}

Future<Map<String, String>> _uploadDriverDocs({
  Uint8List? vehicleBytes,
  Uint8List? stnkBytes,
  Uint8List? simBytes,
}) async {
  final api = ApiService.instance;
  final urls = <String, String>{};
  if (vehicleBytes != null) {
    final url = await api.uploadDriverDocument(
      docType: 'vehicle',
      bytes: vehicleBytes,
    );
    if (url != null) urls['vehicle'] = url;
  }
  if (stnkBytes != null) {
    final url = await api.uploadDriverDocument(
      docType: 'stnk',
      bytes: stnkBytes,
    );
    if (url != null) urls['stnk'] = url;
  }
  if (simBytes != null) {
    final url = await api.uploadDriverDocument(
      docType: 'sim',
      bytes: simBytes,
    );
    if (url != null) urls['sim'] = url;
  }
  return urls;
}

class _DocumentUploadTile extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final String? fileName;
  final Uint8List? previewBytes;
  final String? errorText;
  final ValueChanged<_PickedDocument> onPicked;

  const _DocumentUploadTile({
    required this.label,
    required this.hint,
    required this.icon,
    required this.fileName,
    required this.onPicked,
    this.previewBytes,
    this.errorText,
  });

  Future<void> _pickFromSource(BuildContext context, ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        if (context.mounted) toast(context, 'Foto tidak dapat dibaca');
        return;
      }
      final slug = label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
      final name = file.name.isNotEmpty
          ? file.name
          : '${slug}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      onPicked(_PickedDocument(bytes: bytes, name: name));
    } catch (e) {
      if (context.mounted) toast(context, 'Gagal mengambil foto: $e');
    }
  }

  void _openPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Unggah $label', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: deep)),
            const SizedBox(height: 4),
            const Text('Pilih sumber lampiran dokumen atau foto kendaraan', style: TextStyle(fontSize: 12, color: grey)),
            const SizedBox(height: 14),
            ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFE8F0FE), child: Icon(Icons.camera_alt_rounded, color: navy)),
              title: const Text('Ambil Foto dari Kamera', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Ambil foto langsung dengan kamera perangkat'),
              onTap: () {
                Navigator.pop(ctx);
                _pickFromSource(context, ImageSource.camera);
              },
            ),
            ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFE8F0FE), child: Icon(Icons.photo_library_rounded, color: accent)),
              title: const Text('Pilih dari Galeri', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Pilih gambar yang tersimpan di perangkat'),
              onTap: () {
                Navigator.pop(ctx);
                _pickFromSource(context, ImageSource.gallery);
              },
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final uploaded = fileName != null && fileName!.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _openPicker(c),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: uploaded ? const Color(0xFFF0FAF5) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: errorText != null
                    ? red
                    : uploaded
                        ? const Color(0xFF2EB872)
                        : line,
              ),
            ),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: uploaded ? const Color(0xFFD9F3E5) : bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: previewBytes != null
                    ? Image.memory(previewBytes!, fit: BoxFit.cover)
                    : Icon(
                        uploaded ? Icons.check_circle_rounded : icon,
                        color: uploaded ? const Color(0xFF2EB872) : navy,
                        size: 22,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    uploaded ? fileName! : hint,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: uploaded ? deep : grey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    uploaded ? 'Lampiran siap • Ketuk untuk ganti' : 'Ketuk untuk unggah foto/dokumen',
                    style: TextStyle(fontSize: 11, color: uploaded ? const Color(0xFF2EB872) : grey),
                  ),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: navy.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  uploaded ? 'Ganti' : 'Unggah',
                  style: const TextStyle(color: navy, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ]),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(errorText!, style: const TextStyle(color: red, fontSize: 12)),
          ),
        ],
      ]),
    );
  }
}

class _VehiclePreviewCard extends StatelessWidget {
  final String category;
  final String brand;
  final String plate;
  final String photoName;

  const _VehiclePreviewCard({
    required this.category,
    required this.brand,
    required this.plate,
    required this.photoName,
  });

  @override
  Widget build(BuildContext c) {
    final isMotor = category == 'Motor';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [navy, deep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Icon(
            isMotor ? Icons.two_wheeler_rounded : Icons.directions_car_rounded,
            color: Colors.white,
            size: 36,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isMotor ? 'Motor (Honda / Lainnya)' : 'Mobil',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              brand.isEmpty ? 'Kendaraan belum diisi' : brand,
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              'Plat: ${plate.isEmpty ? '-' : plate.toUpperCase()} • $photoName',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ]),
        ),
      ]),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _k = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _stnkCtrl = TextEditingController();
  final _simCtrl = TextEditingController();

  bool _hidePassword = true;
  bool _submitted = false;
  bool _submitting = false;

  int? _birthDay;
  String? _birthMonth;
  int? _birthYear;

  String _vehicleCategory = 'Motor';
  String? _vehiclePhotoName;
  String? _stnkPhotoName;
  String? _simPhotoName;
  Uint8List? _vehiclePhotoBytes;
  Uint8List? _stnkPhotoBytes;
  Uint8List? _simPhotoBytes;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _passwordCtrl.dispose();
    _brandCtrl.dispose();
    _plateCtrl.dispose();
    _stnkCtrl.dispose();
    _simCtrl.dispose();
    super.dispose();
  }

  String? get _birthError {
    if (!_submitted) return null;
    if (_birthDay == null || _birthMonth == null || _birthYear == null) {
      return 'Tanggal, bulan, dan tahun lahir wajib dipilih';
    }
    if (!_isValidCalendarDate(_birthDay!, _birthMonth!, _birthYear!)) {
      return 'Tanggal lahir tidak valid pada kalender';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitted = true);
    final formValid = _k.currentState!.validate();
    final birthValid = _birthError == null;
    final docsValid = _vehiclePhotoName != null &&
        _stnkPhotoName != null &&
        _simPhotoName != null;

    if (!formValid || !birthValid || !docsValid) {
      toast(context, 'Lengkapi seluruh data diri, kendaraan, STNK, SIM, dan foto terlebih dahulu');
      return;
    }

    setState(() => _submitting = true);
    final res = await FirebaseService.instance.registerDriver(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      password: _passwordCtrl.text,
      address: _addressCtrl.text.trim(),
      birthDay: _birthDay!,
      birthMonth: _birthMonth!,
      birthYear: _birthYear!,
      vehicleCategory: _vehicleCategory,
      vehicleBrand: _brandCtrl.text.trim(),
      plateNumber: _plateCtrl.text.trim().toUpperCase(),
      stnkNumber: _stnkCtrl.text.trim().toUpperCase(),
      simNumber: _simCtrl.text.trim(),
      vehiclePhotoName: _vehiclePhotoName!,
      stnkPhotoName: _stnkPhotoName!,
      simPhotoName: _simPhotoName!,
    );
    if (!mounted) return;

    if (!res.success) {
      setState(() => _submitting = false);
      toast(context, res.errorMessage ?? 'Pendaftaran driver gagal');
      return;
    }

    final uid = res.uid;
    var docUrls = await _uploadDriverDocs(
      vehicleBytes: _vehiclePhotoBytes,
      stnkBytes: _stnkPhotoBytes,
      simBytes: _simPhotoBytes,
    );
    if (uid != null && docUrls.isNotEmpty) {
      await FirebaseService.instance.updateDriverDocumentUrls(
        driverUid: uid,
        vehiclePhotoUrl: docUrls['vehicle'],
        stnkPhotoUrl: docUrls['stnk'],
        simPhotoUrl: docUrls['sim'],
      );
    }
    await ApiService.instance.syncDriver(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      birthDate: _driverBirthDate(_birthDay!, _birthMonth!, _birthYear!),
      vehicleCategory: _vehicleCategory,
      vehicleBrand: _brandCtrl.text.trim(),
      plateNumber: _plateCtrl.text.trim().toUpperCase(),
      stnkNumber: _stnkCtrl.text.trim().toUpperCase(),
      simNumber: _simCtrl.text.trim(),
      vehiclePhotoUrl: docUrls['vehicle'],
      stnkPhotoUrl: docUrls['stnk'],
      simPhotoUrl: docUrls['sim'],
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    driverProfile
      ..name = _nameCtrl.text.trim()
      ..phone = _phoneCtrl.text.trim()
      ..email = _emailCtrl.text.trim()
      ..address = _addressCtrl.text.trim()
      ..birthDay = _birthDay!
      ..birthMonth = _birthMonth!
      ..birthYear = _birthYear!
      ..vehicleCategory = _vehicleCategory
      ..vehicleBrand = _brandCtrl.text.trim()
      ..plateNumber = _plateCtrl.text.trim().toUpperCase()
      ..stnkNumber = _stnkCtrl.text.trim().toUpperCase()
      ..simNumber = _simCtrl.text.trim()
      ..vehiclePhotoName = _vehiclePhotoName!
      ..stnkPhotoName = _stnkPhotoName!
      ..simPhotoName = _simPhotoName!;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const Shell()),
      (r) => false,
    );
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Column(children: [
          const Header('Daftar Driver', sub: 'Lengkapi data diri, kendaraan & dokumen resmi'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _k,
                child: Column(children: [
                  // ── Section 1: Data Diri & Akun ──
                  Box(
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const _SectionTitle(
                        Icons.person_outline_rounded,
                        'Data Diri & Akun',
                        'Identitas pribadi dan alamat tempat tinggal',
                      ),
                      Field(
                        'Nama Lengkap',
                        'Masukkan nama sesuai KTP',
                        ctrl: _nameCtrl,
                        caps: TextCapitalization.words,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                      ),
                      Field(
                        'Nomor HP',
                        '08XXXXXXXXXX',
                        ctrl: _phoneCtrl,
                        type: TextInputType.phone,
                        validator: (v) => RegExp(r'^08\d{8,12}$').hasMatch((v ?? '').trim())
                            ? null
                            : 'Nomor HP tidak valid (awali 08)',
                      ),
                      Field(
                        'Email',
                        'contoh@gmail.com',
                        ctrl: _emailCtrl,
                        type: TextInputType.emailAddress,
                        validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim())
                            ? null
                            : 'Email tidak valid',
                      ),
                      _BirthDatePicker(
                        day: _birthDay,
                        month: _birthMonth,
                        year: _birthYear,
                        onDayChanged: (v) => setState(() => _birthDay = v),
                        onMonthChanged: (v) => setState(() => _birthMonth = v),
                        onYearChanged: (v) => setState(() => _birthYear = v),
                        errorText: _birthError,
                      ),
                      Field(
                        'Alamat Tempat Tinggal',
                        'Nama jalan, dusun/desa, kecamatan, kota',
                        ctrl: _addressCtrl,
                        lines: 3,
                        caps: TextCapitalization.sentences,
                        validator: (v) => (v == null || v.trim().length < 6)
                            ? 'Alamat tempat tinggal wajib diisi lengkap'
                            : null,
                      ),
                      Field(
                        'Password',
                        'Minimal 8 karakter',
                        ctrl: _passwordCtrl,
                        obscure: _hidePassword,
                        suffix: IconButton(
                          icon: Icon(_hidePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: grey),
                          onPressed: () => setState(() => _hidePassword = !_hidePassword),
                        ),
                        validator: (v) => (v ?? '').length >= 8 ? null : 'Minimal 8 karakter',
                      ),
                    ]),
                    pad: const EdgeInsets.all(18),
                  ),

                  const SizedBox(height: 14),

                  // ── Section 2: Kendaraan & Foto Kendaraan ──
                  Box(
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const _SectionTitle(
                        Icons.directions_car_filled_outlined,
                        'Data Kendaraan',
                        'Pilih jenis kendaraan (Motor / Mobil), plat & foto',
                      ),
                      _VehicleTypeSelector(
                        selected: _vehicleCategory,
                        onSelected: (v) => setState(() => _vehicleCategory = v),
                      ),
                      Field(
                        _vehicleCategory == 'Motor'
                            ? 'Merek & Tipe Motor (Honda / Lainnya)'
                            : 'Merek & Tipe Mobil',
                        _vehicleCategory == 'Motor'
                            ? 'Contoh: Honda Vario 150 (Hitam)'
                            : 'Contoh: Toyota Avanza (Putih)',
                        ctrl: _brandCtrl,
                        caps: TextCapitalization.words,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Merek & tipe kendaraan wajib diisi'
                            : null,
                      ),
                      Field(
                        'Plat Kendaraan',
                        'Contoh: BL 4567 KY',
                        ctrl: _plateCtrl,
                        caps: TextCapitalization.characters,
                        validator: (v) => (v == null || v.trim().length < 4)
                            ? 'Plat kendaraan wajib diisi'
                            : null,
                      ),
                      _DocumentUploadTile(
                        label: 'Foto Kendaraan',
                        hint: 'Unggah foto tampak depan/samping kendaraan',
                        icon: _vehicleCategory == 'Motor'
                            ? Icons.two_wheeler_rounded
                            : Icons.directions_car_rounded,
                        fileName: _vehiclePhotoName,
                        previewBytes: _vehiclePhotoBytes,
                        errorText: _submitted && _vehiclePhotoName == null
                            ? 'Foto kendaraan wajib diunggah'
                            : null,
                        onPicked: (doc) => setState(() {
                          _vehiclePhotoName = doc.name;
                          _vehiclePhotoBytes = doc.bytes;
                        }),
                      ),
                      if (_vehiclePhotoName != null)
                        _VehiclePreviewCard(
                          category: _vehicleCategory,
                          brand: _brandCtrl.text.trim(),
                          plate: _plateCtrl.text.trim(),
                          photoName: _vehiclePhotoName!,
                        ),
                    ]),
                    pad: const EdgeInsets.all(18),
                  ),

                  const SizedBox(height: 14),

                  // ── Section 3: Dokumen STNK & SIM ──
                  Box(
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const _SectionTitle(
                        Icons.badge_outlined,
                        'Dokumen Legalitas (STNK & SIM)',
                        'Nomor dan lampiran foto dokumen yang masih berlaku',
                      ),
                      Field(
                        'Nomor STNK',
                        'Masukkan nomor registrasi STNK',
                        ctrl: _stnkCtrl,
                        caps: TextCapitalization.characters,
                        validator: (v) => (v == null || v.trim().length < 5)
                            ? 'Nomor STNK wajib diisi'
                            : null,
                      ),
                      _DocumentUploadTile(
                        label: 'Foto STNK',
                        hint: 'Unggah foto lembar STNK asli',
                        icon: Icons.description_outlined,
                        fileName: _stnkPhotoName,
                        previewBytes: _stnkPhotoBytes,
                        errorText: _submitted && _stnkPhotoName == null
                            ? 'Foto STNK wajib diunggah'
                            : null,
                        onPicked: (doc) => setState(() {
                          _stnkPhotoName = doc.name;
                          _stnkPhotoBytes = doc.bytes;
                        }),
                      ),
                      Field(
                        _vehicleCategory == 'Motor' ? 'Nomor SIM C' : 'Nomor SIM A',
                        'Contoh: 1234-5678-9012',
                        ctrl: _simCtrl,
                        validator: (v) => (v == null || v.trim().length < 6)
                            ? 'Nomor SIM wajib diisi'
                            : null,
                      ),
                      _DocumentUploadTile(
                        label: _vehicleCategory == 'Motor' ? 'Foto SIM C' : 'Foto SIM A',
                        hint: 'Unggah foto kartu SIM yang masih berlaku',
                        icon: Icons.credit_card_rounded,
                        fileName: _simPhotoName,
                        previewBytes: _simPhotoBytes,
                        errorText: _submitted && _simPhotoName == null
                            ? 'Foto SIM wajib diunggah'
                            : null,
                        onPicked: (doc) => setState(() {
                          _simPhotoName = doc.name;
                          _simPhotoBytes = doc.bytes;
                        }),
                      ),
                    ]),
                    pad: const EdgeInsets.all(18),
                  ),

                  const SizedBox(height: 18),
                  Btn('Daftar Sebagai Driver', _submit, loading: _submitting),
                  const SizedBox(height: 12),
                  Text.rich(TextSpan(children: [
                    const TextSpan(text: 'Sudah punya akun? ', style: TextStyle(color: grey)),
                    WidgetSpan(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(c),
                        child: const Text('Login', style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ])),
                  const SizedBox(height: 20),
                ]),
              ),
            ),
          ),
        ]),
      );
}

// ───────── Shell (bottom nav) ─────────
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  @override
  Widget build(BuildContext c) => Scaffold(
        body: IndexedStack(index: i, children: [
          HomePage(onTab: (v) => setState(() => i = v)),
          const HistoryPage(back: false),
          const ChatListPage(),
          const ProfilePage(),
        ]),
        bottomNavigationBar: NavigationBar(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFDCE7F6),
          selectedIndex: i,
          onDestinationSelected: (v) => setState(() => i = v),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Beranda'),
            NavigationDestination(icon: Icon(Icons.access_time_filled), label: 'Riwayat'),
            NavigationDestination(icon: Icon(Icons.chat_bubble), label: 'Chat'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Profil'),
          ],
        ),
      );
}

// ───────── Home ─────────
class HomePage extends StatefulWidget {
  final void Function(int) onTab;
  const HomePage({super.key, required this.onTab});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool online = false;
  bool _checkingLocation = false;
  LatLng? _driverCoords;
  int _orderCount = 0;
  int _totalEarnings = 0;
  double _avgRating = 0.0;
  int _ratingCount = 0;
  String? _latestComment;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ratingsSub;

  @override
  void initState() {
    super.initState();
    unawaited(_loadHomeStats());
    _listenDriverRatings();
  }

  @override
  void dispose() {
    _ratingsSub?.cancel();
    super.dispose();
  }

  void _listenDriverRatings() {
    final fb = FirebaseService.instance;
    final uid = fb.currentUid;
    if (!fb.isInitialized || fb.firestore == null || uid == null) return;
    _ratingsSub?.cancel();
    _ratingsSub = fb.firestore!
        .collection('ratings')
        .where('driverUid', isEqualTo: uid)
        .snapshots()
        .listen((ratingSnap) {
      if (!mounted) return;
      final docs = ratingSnap.docs.toList()
        ..sort((a, b) {
          final ta = a.data()['createdAt'];
          final tb = b.data()['createdAt'];
          final da = ta is Timestamp ? ta.millisecondsSinceEpoch : 0;
          final db = tb is Timestamp ? tb.millisecondsSinceEpoch : 0;
          return db.compareTo(da);
        });
      var ratingTotal = 0.0;
      String? newestComment;
      for (final doc in docs) {
        final d = doc.data();
        final r = d['rating'];
        if (r is num) ratingTotal += r.toDouble();
        if (newestComment == null) {
          final c = (d['comment'] ?? '').toString().trim();
          if (c.isNotEmpty) newestComment = c;
        }
      }
      setState(() {
        _ratingCount = docs.length;
        _avgRating = docs.isEmpty ? 0.0 : ratingTotal / docs.length;
        _latestComment = newestComment;
      });
    }, onError: (_) {});
  }

  Future<void> _loadHomeStats() async {
    final fb = FirebaseService.instance;
    final uid = fb.currentUid;
    if (!fb.isInitialized || fb.firestore == null || uid == null) return;
    try {
      final snap = await fb.firestore!
          .collection('payments')
          .where('driverUid', isEqualTo: uid)
          .get();
      var sum = 0;
      for (final doc in snap.docs) {
        sum += _parseRupiah((doc.data()['totalAmount'] ?? '0').toString());
      }

      if (!mounted) return;
      setState(() {
        _orderCount = snap.docs.length;
        _totalEarnings = sum;
      });
    } catch (_) {
      // Abaikan jika offline.
    }
  }

  Widget _buildIncomingOrders({
    String? activeDocId,
    String? activePassengerName,
  }) {
    final stream = FirebaseService.instance.watchSearchingOrders();
    if (stream == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 14),
        child: Box(
          Text(
            'Firebase belum siap. Pastikan HP terhubung internet & sudah login akun Driver.',
            style: TextStyle(color: red, fontSize: 12),
          ),
          color: Color(0xFFFFF1F1),
        ),
      );
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Box(
              Text(
                'Gagal memuat order masuk: ${snapshot.error}',
                style: const TextStyle(color: red, fontSize: 12),
              ),
              color: const Color(0xFFFFF1F1),
            ),
          );
        }
        final docs = (snapshot.data?.docs ?? const [])
            .where((doc) => doc.id != activeDocId)
            .toList()
          ..sort((a, b) => _chatTimestampMillis(b).compareTo(_chatTimestampMillis(a)));
        if (docs.isEmpty) {
          if (activeDocId != null) return const SizedBox.shrink();
          return const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Box(
              Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Menunggu order masuk dari penumpang secara real-time...',
                      style: TextStyle(color: grey, fontSize: 12),
                    ),
                  ),
                ],
              ),
              color: bg,
            ),
          );
        }

        final isBusy = activeDocId != null && activeDocId.isNotEmpty;
        final busyOwner = (activePassengerName != null && activePassengerName.trim().isNotEmpty)
            ? activePassengerName.trim()
            : 'penumpang lain';

        return Column(
          children: [
            if (isBusy)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Box(
                  Row(
                    children: [
                      const Icon(Icons.notifications_active_rounded, color: Color(0xFFE67E22), size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${docs.length} order masuk terdeteksi, tetapi Anda tidak dapat menerimanya karena sedang mengantar $busyOwner (Aturan 1 Driver • 1 Penumpang).',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF9A5B00)),
                        ),
                      ),
                    ],
                  ),
                  color: const Color(0xFFFFF4E5),
                ),
              ),
            ...docs.take(3).map((doc) {
            final d = doc.data();
            final pickup = (d['pickupTitle'] ?? 'Lokasi jemput').toString();
            final dest = (d['destinationTitle'] ?? 'Tujuan').toString();
            final fareText = (d['fareText'] ?? rp(kOrder.fare)).toString();
            final rideType = (d['rideType'] ?? 'KuyRide Motor').toString();
            final passengerName = (d['passengerName'] ?? 'Penumpang').toString();
            final distKm = d['distanceKm'] is num
                ? (d['distanceKm'] as num).toStringAsFixed(1)
                : '${kOrder.km}';

            return Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Box(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isBusy
                                  ? const Color(0xFFFFF4E5)
                                  : const Color(0xFFE6F7EE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              isBusy
                                  ? 'Order Masuk (Terkunci) • $rideType'
                                  : 'Order Masuk • $rideType',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isBusy
                                    ? const Color(0xFFE67E22)
                                    : const Color(0xFF2EB872),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          fareText,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: navy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Penumpang: $passengerName',
                      style: const TextStyle(fontSize: 12, color: grey, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    RouteInfo(pickup, dest, pickLabel: 'Jarak • $distKm km'),
                    const SizedBox(height: 12),
                    if (isBusy)
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFE67E22),
                            side: const BorderSide(color: Color(0xFFF3C583)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            showDialog<void>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Order Tidak Dapat Diambil'),
                                content: Text(
                                  'Order dari $passengerName tidak bisa diterima karena Anda sedang melayani $busyOwner.\n\nAturan KuyGo: 1 Driver hanya boleh melayani 1 Penumpang dalam satu waktu. Selesaikan perjalanan aktif terlebih dahulu.',
                                ),
                                actions: [
                                  FilledButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Mengerti'),
                                  ),
                                ],
                              ),
                            );
                          },
                          icon: const Icon(Icons.lock_outline_rounded, size: 18),
                          label: const Text(
                            'Sedang Mengantar Penumpang Lain',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ),
                      )
                    else
                      Btn('Terima Order', () async {
                        final res = await FirebaseService.instance.acceptOrderChecked(
                          orderDocId: doc.id,
                          driverName: driverProfile.name,
                          driverPhone: driverProfile.phone,
                          vehicleInfo: driverProfile.vehicleBrand,
                          plateNumber: driverProfile.plateNumber,
                        );
                        if (!mounted) return;
                        if (res.ok) {
                          _applyActiveOrderFromDoc(doc.id, d);
                          if (activeOrderCode != null && activeOrderCode!.isNotEmpty) {
                            unawaited(ApiService.instance.syncOrderByCode(
                              orderCode: activeOrderCode!,
                              status: 'accepted',
                              driverEmail: driverProfile.email,
                            ));
                          }
                          unawaited(FirebaseService.instance.syncChatSession(
                            sessionId: 'order_${doc.id}',
                            driverName: driverProfile.name,
                            passengerName: passengerName,
                            vehicleInfo: driverProfile.vehicleBrand,
                            plateNumber: driverProfile.plateNumber,
                            route: '$pickup ➔ $dest',
                          ));
                          go(this.context, const StartTripPage());
                        } else {
                          toast(this.context, res.message);
                        }
                      }),
                  ],
                ),
                color: isBusy ? const Color(0xFFFFFAF2) : const Color(0xFFF4F8FF),
              ),
            );
          }),
          ],
        );
      },
    );
  }

  void _applyActiveOrderFromDoc(String docId, Map<String, dynamic> d) {
    final pickup = (d['pickupTitle'] ?? 'Lokasi jemput').toString();
    final dest = (d['destinationTitle'] ?? 'Tujuan').toString();
    final fareText = (d['fareText'] ?? rp(kOrder.fare)).toString();
    final passengerName = (d['passengerName'] ?? 'Penumpang').toString();
    final fareNum = _parseRupiah(fareText);
    final parsedKm =
        d['distanceKm'] is num ? (d['distanceKm'] as num).toDouble() : kOrder.km;
    final parsedMin =
        d['durationMinutes'] is num ? (d['durationMinutes'] as num).toInt() : kOrder.minutes;

    activeOrderDocId = docId;
    activeOrderCode = (d['orderCode'] ?? '').toString();
    activeOrder = Order(
      pickup,
      (d['pickupAddress'] ?? '').toString(),
      dest,
      (d['destinationAddress'] ?? '').toString(),
      passengerName,
      (d['passengerPhone'] ?? '').toString(),
      parsedKm,
      parsedMin,
      fareNum > 0 ? fareNum : kOrder.fare,
    );
    if (d['pickupLat'] is num && d['pickupLng'] is num) {
      activePickupCoords = LatLng(
        (d['pickupLat'] as num).toDouble(),
        (d['pickupLng'] as num).toDouble(),
      );
    }
    if (d['destLat'] is num && d['destLng'] is num) {
      activeDestCoords = LatLng(
        (d['destLat'] as num).toDouble(),
        (d['destLng'] as num).toDouble(),
      );
    }
  }

  Future<void> _set(bool v) async {
    if (v == online && !_checkingLocation) return;
    if (!v) {
      if (activeOrderDocId != null && activeOrderDocId!.isNotEmpty) {
        toast(context, 'Selesaikan perjalanan aktif terlebih dahulu sebelum Offline.');
        return;
      }
      setState(() {
        online = false;
        _driverCoords = null;
      });
      unawaited(ApiService.instance.setDriverOnline(
        email: driverProfile.email,
        isOnline: false,
      ));
      return;
    }
    if (_checkingLocation) return;
    setState(() => _checkingLocation = true);
    final res = await LocationService.requestCurrentLocation();
    if (!mounted) return;
    setState(() => _checkingLocation = false);

    if (!res.isSuccess || res.coords == null) {
      await _showLocationRequiredDialog(res.status);
      return;
    }

    final coords = res.coords!;
    setState(() {
      online = true;
      _driverCoords = coords;
    });
    unawaited(ApiService.instance.setDriverOnline(
      email: driverProfile.email,
      isOnline: true,
      latitude: coords.latitude,
      longitude: coords.longitude,
    ));
    go(context, const SearchOrderPage());
  }

  Future<void> _showLocationRequiredDialog(LocationStatus status) {
    final permanentlyDenied = status == LocationStatus.permissionDeniedForever;
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lokasi/GPS Belum Aktif'),
        content: Text(
          permanentlyDenied
              ? 'Izin lokasi ditolak permanen. Aktifkan izin lokasi untuk KuyGo Driver di Pengaturan agar Anda bisa online dan menerima order.'
              : 'Nyalakan fitur lokasi (GPS) dan beri izin lokasi agar Anda bisa online dan menerima order di sekitar penumpang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (permanentlyDenied) {
                LocationService.openAppSettings();
              } else {
                LocationService.openLocationSettings();
              }
            },
            child: const Text('Aktifkan Lokasi'),
          ),
        ],
      ),
    );
  }

  Widget _mode(String t, String s, bool on, IconData ic, VoidCallback tap) => Expanded(
        child: GestureDetector(
          onTap: tap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 22),
            decoration: BoxDecoration(
                color: on ? navy : const Color(0xFFC5D5E8), borderRadius: BorderRadius.circular(18)),
            child: Column(children: [
              CircleAvatar(
                  backgroundColor: on ? Colors.white : const Color(0xFFB0C8EC),
                  child: Icon(ic, color: on ? navy : Colors.white)),
              const SizedBox(height: 8),
              Text(t, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
              Text(s, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
        ),
      );

  Widget _quick(IconData i, String t, VoidCallback tap) => Expanded(
        child: GestureDetector(
          onTap: tap,
          child: Box(
              Column(children: [
                Icon(i, color: navy, size: 28),
                const SizedBox(height: 6),
                Text(t, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: navy, fontWeight: FontWeight.w500)),
              ]),
              pad: const EdgeInsets.symmetric(vertical: 16)),
        ),
      );

  @override
  Widget build(BuildContext c) => Column(children: [
        Container(
          padding: EdgeInsets.fromLTRB(24, MediaQuery.of(c).padding.top + 16, 20, 28),
          decoration: const BoxDecoration(
              color: navy, borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
          child: Row(children: [
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Halo, ${driverName.split(' ').first} 👋',
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Row(children: [
                CircleAvatar(radius: 6, backgroundColor: online ? const Color(0xFF4CD964) : Colors.white54),
                const SizedBox(width: 8),
                Text(online ? 'Online' : 'Offline', style: const TextStyle(color: Colors.white)),
              ]),
              if (online && _driverCoords != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'GPS: ${LocationService.formatCoords(_driverCoords!)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ),
            ])),
            Switch(value: online, onChanged: _set, activeThumbColor: Colors.white, activeTrackColor: accent),
          ]),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadHomeStats,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ── Mini Peta Live GPS Driver ──
                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      FlutterMap(
                        options: MapOptions(
                          initialCenter: _driverCoords ??
                              const LatLng(5.1801, 97.1424),
                          initialZoom: 14.5,
                          interactionOptions: const InteractionOptions(
                            flags: InteractiveFlag.none,
                          ),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.kuygo.kuygo_driver',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _driverCoords ??
                                    const LatLng(5.1801, 97.1424),
                                width: 38,
                                height: 38,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: online ? const Color(0xFF2EB872) : navy,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 3),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.25),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.navigation_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                online
                                    ? Icons.gps_fixed_rounded
                                    : Icons.gps_off_rounded,
                                size: 14,
                                color: online
                                    ? const Color(0xFF2EB872)
                                    : grey,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                online ? 'GPS Aktif • Siap Jemput' : 'GPS Standby',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: deep,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ── Kartu Kendaraan & Rating Live ──
                Box(
                  Column(
                    children: [
                      Row(
                        children: [
                          Avatar(
                            driverProfile.name,
                            r: 26,
                            image: driverProfile.avatarImage,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  driverProfile.vehicleBrand,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: deep,
                                  ),
                                ),
                                Text(
                                  '${driverProfile.vehicleCategory} • ${driverProfile.plateNumber}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: grey,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _showDriverReviewsSheet(c),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF8E1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star_rounded,
                                      color: Colors.amber, size: 18),
                                  const SizedBox(width: 4),
                                  Text(
                                    _ratingCount == 0
                                        ? 'Baru'
                                        : _avgRating.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: deep,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_ratingCount > 0) ...[
                        const SizedBox(height: 10),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _showDriverReviewsSheet(c),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _latestComment != null
                                        ? 'Ulasan terbaru ($_ratingCount total): "$_latestComment"'
                                        : 'Total $_ratingCount ulasan dari penumpang',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: deep,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.chevron_right_rounded,
                                    size: 18, color: grey),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          border: Border.all(color: line),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Stat('Order tercatat', '$_orderCount'),
                            const SizedBox(height: 40, child: VerticalDivider()),
                            Stat('Total pendapatan', rp(_totalEarnings)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      // ── Target Harian Progress Bar ──
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Target harian (10 order)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: deep,
                                ),
                              ),
                              Text(
                                '${_orderCount.clamp(0, 10)}/10',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (_orderCount / 10).clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: line,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFF2EB872)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ── Mode Toggle Online / Offline ──
                Row(children: [
                  _mode('Online', 'Terima order', online, Icons.person_add_alt_1, () => _set(true)),
                  const SizedBox(width: 14),
                  _mode('Offline', 'Tidak terima order', !online, Icons.person_off, () => _set(false)),
                ]),
                const SizedBox(height: 14),

                if (!online)
                  Box(
                    Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.power_settings_new_rounded,
                            size: 38,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Anda sedang Offline',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: deep,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Aktifkan mode Online agar pesanan penumpang langsung masuk secara real-time.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: grey, fontSize: 12),
                        ),
                        const SizedBox(height: 14),
                        Btn('Aktifkan Online Sekarang', () => _set(true)),
                      ],
                    ),
                  )
                else ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Menu cepat',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: deep, fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    _quick(Icons.history, 'Riwayat\norder', () => widget.onTab(1)),
                    const SizedBox(width: 10),
                    _quick(Icons.account_balance_wallet, 'Pendapatan', () => go(c, const EarningsPage())),
                    const SizedBox(width: 10),
                    _quick(Icons.person, 'Profil', () => widget.onTab(3)),
                  ]),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseService.instance.watchDriverActiveOrders(),
                    builder: (context, activeSnap) {
                      final activeDocs = activeSnap.data?.docs ?? const [];
                      final hasRemoteActive = activeDocs.isNotEmpty;
                      final activeDoc = hasRemoteActive ? activeDocs.first : null;
                      final activeData = activeDoc?.data();
                      final activeDocId = activeDoc?.id;
                      final activeStatus = (activeData?['status'] ?? '').toString();
                      final activePassenger = activeData != null
                          ? (activeData['passengerName'] ?? 'Penumpang').toString()
                          : null;

                      if (activeDoc != null && activeData != null) {
                        _applyActiveOrderFromDoc(activeDoc.id, activeData);
                      } else if (activeSnap.connectionState == ConnectionState.active &&
                          activeDocs.isEmpty) {
                        activeOrderDocId = null;
                        activeOrderCode = null;
                      }

                      return Column(
                        children: [
                          if (activeDoc != null && activeData != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: Box(
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCE8FF),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            activeStatus == 'on_trip'
                                                ? 'Perjalanan Aktif • Di Perjalanan'
                                                : activeStatus == 'arrived'
                                                    ? 'Perjalanan Aktif • Sampai Tujuan'
                                                    : 'Perjalanan Aktif • Mulai Perjalanan',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: navy,
                                            ),
                                          ),
                                        ),
                                        const Text(
                                          '1 Driver • 1 Penumpang',
                                          style: TextStyle(fontSize: 11, color: grey, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Penumpang: ${activePassenger ?? activeOrder.passenger}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, color: deep, fontSize: 14),
                                    ),
                                    const SizedBox(height: 6),
                                    RouteInfo(activeOrder.pickup, activeOrder.dest),
                                    const SizedBox(height: 12),
                                    Btn('Lanjutkan Perjalanan', () {
                                      _applyActiveOrderFromDoc(activeDoc.id, activeData);
                                      if (activeStatus == 'on_trip') {
                                        go(c, const TripPage(initialStage: 1));
                                      } else if (activeStatus == 'arrived') {
                                        go(c, const TripPage(initialStage: 2));
                                      } else {
                                        go(c, const StartTripPage());
                                      }
                                    }),
                                  ],
                                ),
                                color: const Color(0xFFEEF4FF),
                              ),
                            ),
                          _buildIncomingOrders(
                            activeDocId: activeDocId,
                            activePassengerName: activePassenger,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ]);
}

// ───────── Order flow ─────────
class SearchOrderPage extends StatelessWidget {
  const SearchOrderPage({super.key});
  Widget _s(String l, String v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l, style: const TextStyle(color: grey, fontSize: 12)),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w700, color: deep)),
      ]);
  @override
  Widget build(BuildContext c) => Scaffold(
        body: Column(children: [
          const Header('Mencari Order'),
          Expanded(
              child: Stack(children: [
            const MapMock(),
            Positioned(
                right: 12,
                top: 12,
                child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(20)),
                    child: const Text('3.1 km', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)))),
          ])),
          Sheet([
            RouteInfo(activeOrder.pickup, activeOrder.dest, pickLabel: 'Lokasi: Anda'),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _s('Jarak', '${activeOrder.km} km'),
              _s('Tarif', rp(activeOrder.fare)),
              _s('Durasi', '${activeOrder.minutes} menit'),
            ]),
            const SizedBox(height: 16),
            const Text('Informasi Penumpang', style: TextStyle(fontWeight: FontWeight.w700, color: deep)),
            const SizedBox(height: 10),
            const PassengerRow(),
            const SizedBox(height: 16),
            Btn('Terima Order', () => go(c, const StartTripPage())),
          ]),
        ]),
      );
}

class _BusyIncomingOrderNotice extends StatefulWidget {
  const _BusyIncomingOrderNotice();

  @override
  State<_BusyIncomingOrderNotice> createState() =>
      _BusyIncomingOrderNoticeState();
}

class _BusyIncomingOrderNoticeState extends State<_BusyIncomingOrderNotice> {
  final Set<String> _seenIds = <String>{};
  String? _dismissedTopId;

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseService.instance.watchSearchingOrders();
    if (stream == null) return const SizedBox.shrink();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final docs = (snapshot.data?.docs ?? const [])
            .where((d) => d.id != activeOrderDocId)
            .toList()
          ..sort((a, b) => _chatTimestampMillis(b).compareTo(_chatTimestampMillis(a)));
        if (docs.isEmpty) return const SizedBox.shrink();

        final newest = docs.first;
        final d = newest.data();
        final passenger = (d['passengerName'] ?? 'Penumpang').toString();
        final pickup = (d['pickupTitle'] ?? 'Lokasi jemput').toString();
        final dest = (d['destinationTitle'] ?? 'Tujuan').toString();
        final fare = (d['fareText'] ?? '').toString();

        if (!_seenIds.contains(newest.id)) {
          _seenIds.add(newest.id);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: const Color(0xFF9A5B00),
                duration: const Duration(seconds: 4),
                content: Text(
                  'Order masuk dari $passenger ($fare) ditolak otomatis: sedang melayani ${activeOrder.passenger} (1 Driver 1 Penumpang).',
                ),
              ),
            );
          });
        }

        if (_dismissedTopId == newest.id) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4E5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF3C583)),
            boxShadow: const [
              BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.notifications_active_rounded, color: Color(0xFFE67E22), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Order Baru Masuk • $passenger ${fare.isNotEmpty ? "($fare)" : ""}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: Color(0xFF7A4400),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$pickup ➔ $dest',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: deep),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tidak bisa diterima karena sedang mengantar ${activeOrder.passenger} (1 Driver 1 Penumpang).',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFB25E09),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF9A5B00)),
                onPressed: () => setState(() => _dismissedTopId = newest.id),
              ),
            ],
          ),
        );
      },
    );
  }
}

class StartTripPage extends StatelessWidget {
  const StartTripPage({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        body: Column(children: [
          const Header('Mulai perjalanan'),
          Expanded(
            child: Stack(
              children: [
                MapMock(
                  pickup: activePickupCoords,
                  dest: activeDestCoords,
                ),
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _BusyIncomingOrderNotice(),
                ),
              ],
            ),
          ),
          Sheet([
            const PassengerRow(),
            const SizedBox(height: 14),
            RouteInfo(
              activeOrder.pickupCity.isEmpty
                  ? activeOrder.pickup
                  : '${activeOrder.pickup}\n${activeOrder.pickupCity}',
              activeOrder.dest,
            ),
            const SizedBox(height: 10),
            Center(
                child: Column(children: [
              Text(TimeOfDay.now().format(c), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: deep)),
              const Text('Waktu penjemputan', style: TextStyle(color: grey)),
            ])),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: Btn(
                  'Chat',
                  () {
                    if (activeOrderDocId != null &&
                        activeOrderDocId!.isNotEmpty) {
                      final session = ChatSession(
                        id: 'order_$activeOrderDocId',
                        driverName: driverProfile.name,
                        passengerName: activeOrder.passenger,
                        vehicleInfo: driverProfile.vehicleBrand,
                        plateNumber: driverProfile.plateNumber,
                        route: '${activeOrder.pickup} ➔ ${activeOrder.dest}',
                        createdAt: DateTime.now(),
                      );
                      go(c, ChatRoomPage(activeOrder.passenger, session: session));
                    } else {
                      go(c, const ChatListPage(back: true));
                    }
                  },
                  outline: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Btn(
                  'Telepon',
                  () => go(c, CallPage(activeOrder.passenger, phone: activeOrder.phone)),
                  outline: true,
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Btn('Mulai perjalanan', () {
              final docId = activeOrderDocId;
              if (docId != null) {
                // Status awal TripPage adalah stage 0 ('accepted' = menuju lokasi jemput)
                unawaited(FirebaseService.instance.updateOrderStatus(docId, 'accepted'));
              }
              if (activeOrderCode != null && activeOrderCode!.isNotEmpty) {
                unawaited(ApiService.instance.syncOrderByCode(
                  orderCode: activeOrderCode!,
                  status: 'accepted',
                  driverEmail: driverProfile.email,
                ));
              }
              go(c, const TripPage());
            }),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () {
                  showDialog<void>(
                    context: c,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Batalkan Order?'),
                      content: const Text(
                        'Order akan dibatalkan dan tercatat sebagai Dibatalkan untuk penumpang dan admin.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Tidak'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: red),
                          onPressed: () {
                            final docId = activeOrderDocId;
                            if (docId != null) {
                              unawaited(FirebaseService.instance.updateOrderStatus(docId, 'cancelled'));
                            }
                            if (activeOrderCode != null && activeOrderCode!.isNotEmpty) {
                              unawaited(ApiService.instance.syncOrderByCode(
                                orderCode: activeOrderCode!,
                                status: 'cancelled',
                                driverEmail: driverProfile.email,
                              ));
                            }
                            activeOrderDocId = null;
                            activeOrderCode = null;
                            Navigator.pop(ctx);
                            home(c);
                          },
                          child: const Text('Ya, Batalkan'),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text(
                  'Batalkan Order',
                  style: TextStyle(color: red, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ]),
        ]),
      );
}

class TripPage extends StatefulWidget {
  final int initialStage;
  const TripPage({super.key, this.initialStage = 0});
  @override
  State<TripPage> createState() => _TripPageState();
}

class _TripPageState extends State<TripPage> {
  late int stage = widget.initialStage.clamp(0, 2);
  Timer? _gpsTimer;
  static const titles = ['Menuju lokasi jemput', 'Perjalanan sedang berlangsung', 'Tiba di Tujuan'];
  static const btns = ['Penumpang sudah naik', 'Sampai di tujuan', 'Selesai'];

  @override
  void initState() {
    super.initState();
    unawaited(_broadcastDriverLocation());
    _gpsTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_broadcastDriverLocation()),
    );
  }

  @override
  void dispose() {
    _gpsTimer?.cancel();
    super.dispose();
  }

  Future<void> _broadcastDriverLocation() async {
    final docId = activeOrderDocId;
    if (docId == null || docId.isEmpty) return;
    final res = await LocationService.requestCurrentLocation();
    if (!mounted || !res.isSuccess || res.coords == null) return;
    await FirebaseService.instance.updateOrderLocation(
      orderDocId: docId,
      lat: res.coords!.latitude,
      lng: res.coords!.longitude,
    );
  }

  Widget _dot(int i) => CircleAvatar(radius: 7, backgroundColor: i <= stage ? accent : const Color(0xFF7A8499));
  Widget _ln(int i) => Expanded(child: Container(height: 2, color: i < stage ? accent : line));

  @override
  Widget build(BuildContext c) {
    final subs = ['Menuju ${activeOrder.pickup}', 'Menuju ${activeOrder.dest}', 'Tiba di ${activeOrder.dest}'];
    return Scaffold(
      body: Column(children: [
        const Header('Navigasi order'),
        Expanded(
          child: Stack(
            children: [
              MapMock(
                pickup: activePickupCoords,
                dest: activeDestCoords,
              ),
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _BusyIncomingOrderNotice(),
              ),
            ],
          ),
        ),
        Sheet([
          const PassengerRow(),
          const SizedBox(height: 16),
          Text(titles[stage], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: deep)),
          Text(subs[stage], style: const TextStyle(color: grey)),
          const SizedBox(height: 16),
          Row(children: [_dot(0), _ln(0), _dot(1), _ln(1), _dot(2)]),
          const SizedBox(height: 6),
          const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Jemput', style: TextStyle(fontSize: 12)),
            Text('Menuju', style: TextStyle(fontSize: 12)),
            Text('Tiba', style: TextStyle(fontSize: 12)),
          ]),
          const SizedBox(height: 14),
          RouteInfo(activeOrder.pickup, activeOrder.dest, pickLabel: 'Lokasi jemput'),
          const SizedBox(height: 16),
          Btn(btns[stage], () {
            final docId = activeOrderDocId;
            if (stage == 0) {
              setState(() => stage = 1);
              if (docId != null) {
                unawaited(FirebaseService.instance.updateOrderStatus(docId, 'on_trip'));
              }
              if (activeOrderCode != null && activeOrderCode!.isNotEmpty) {
                unawaited(ApiService.instance.syncOrderByCode(
                  orderCode: activeOrderCode!,
                  status: 'on_trip',
                  driverEmail: driverProfile.email,
                ));
              }
            } else if (stage == 1) {
              setState(() => stage = 2);
              if (docId != null) {
                unawaited(FirebaseService.instance.updateOrderStatus(docId, 'arrived'));
              }
              if (activeOrderCode != null && activeOrderCode!.isNotEmpty) {
                unawaited(ApiService.instance.syncOrderByCode(
                  orderCode: activeOrderCode!,
                  status: 'arrived',
                  driverEmail: driverProfile.email,
                ));
              }
            } else {
              if (docId != null) {
                unawaited(FirebaseService.instance.updateOrderStatus(docId, 'completed'));
              }
              if (activeOrderCode != null && activeOrderCode!.isNotEmpty) {
                unawaited(ApiService.instance.syncOrderByCode(
                  orderCode: activeOrderCode!,
                  status: 'completed',
                  driverEmail: driverProfile.email,
                ));
              }
              go(c, const PaymentPage());
            }
          }),
        ]),
      ]),
    );
  }
}

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key});
  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  static const _methods = [
    ('gopay', 'GoPay', 'e-wallet', Color(0xFF00AED6), Icons.account_balance_wallet),
    ('midtrans', 'Midtrans / QRIS', 'pembayaran otomatis', Color(0xFF2962FF), Icons.qr_code_2),
    ('cash', 'Tunai / Cash', 'bayar langsung ke driver', Color(0xFF2EB872), Icons.payments_outlined),
  ];

  String _selectedId = 'gopay';
  String _paymentStatus = 'pending'; // pending | pending_cash | paid
  String? _remoteMethodName;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _paymentSub;
  late final String _orderCode =
      (activeOrderCode != null && activeOrderCode!.isNotEmpty)
          ? activeOrderCode!
          : 'KYG-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final docId = activeOrderDocId;
    if (FirebaseService.instance.isInitialized && docId != null && docId.isNotEmpty) {
      _paymentSub = FirebaseFirestore.instance
          .collection('orders')
          .doc(docId)
          .snapshots()
          .listen((snap) {
        final data = snap.data();
        if (data == null || !mounted) return;
        final status = (data['paymentStatus'] as String?) ?? 'pending';
        final methodId = data['paymentMethodId'] as String?;
        final methodName = data['paymentMethodName'] as String?;
        setState(() {
          _paymentStatus = status;
          if (methodName != null && methodName.isNotEmpty) {
            _remoteMethodName = methodName;
          }
          if (methodId == 'tunai' || methodId == 'cash') {
            _selectedId = 'cash';
          } else if (methodId == 'gopay') {
            _selectedId = 'gopay';
          } else if (methodId != null && methodId.isNotEmpty) {
            _selectedId = 'midtrans';
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _paymentSub?.cancel();
    super.dispose();
  }

  (String, String, String, Color, IconData) get _current =>
      _methods.firstWhere((m) => m.$1 == _selectedId, orElse: () => _methods.first);

  Future<void> _confirmAndFinish() async {
    if (_saving) return;
    setState(() => _saving = true);
    final selected = _current;
    final methodLabel = _remoteMethodName ?? selected.$2;
    // Jangan catat ulang jika Passenger sudah mencatat pembayaran ('paid') agar pendapatan tidak ganda.
    if (_paymentStatus != 'paid') {
      await FirebaseService.instance.recordPayment(
        paymentMethodId: selected.$1,
        paymentMethodName: methodLabel,
        totalAmount: rp(activeOrder.fare),
        orderId: _orderCode,
        driverUid: FirebaseService.instance.currentUid,
      );
    }
    final docId = activeOrderDocId;
    if (docId != null) {
      unawaited(FirebaseService.instance.updateOrderStatus(docId, 'completed'));
      unawaited(FirebaseService.instance.updateOrderPaymentStatus(
        orderDocId: docId,
        paymentStatus: 'paid',
        paymentMethodId: selected.$1,
        paymentMethodName: methodLabel,
      ));
    }
    unawaited(ApiService.instance.syncOrderByCode(
      orderCode: _orderCode,
      status: 'completed',
      driverEmail: driverProfile.email,
      paymentMethod: selected.$1,
      paymentStatus: 'paid',
    ));
    activeOrderDocId = null;
    activeOrderCode = null;
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryPage(
          orderCode: _orderCode,
          paymentMethod: methodLabel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final selected = _current;
    final isPaid = _paymentStatus == 'paid';
    final isPendingCash = _paymentStatus == 'pending_cash';
    final badgeBg = isPaid
        ? const Color(0xFFE6F7EE)
        : isPendingCash
            ? const Color(0xFFEFF5FF)
            : const Color(0xFFFFF4E5);
    final badgeFg = isPaid
        ? const Color(0xFF2EB872)
        : isPendingCash
            ? accent
            : const Color(0xFFE67E22);
    final badgeText = isPaid
        ? 'Lunas'
        : isPendingCash
            ? 'Bayar Tunai'
            : 'Menunggu Pembayaran';
    final methodDisplay = _remoteMethodName ?? selected.$2;

    return Scaffold(
      body: Column(children: [
        const Header('Pembayaran'),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'ID: #$_orderCode',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, color: deep, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badgeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badgeFg),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(),
              const Text('Detail Tarif', style: TextStyle(fontWeight: FontWeight.w700, color: deep)),
              Kv('Tarif perjalanan', rp(activeOrder.fare)),
              const Kv('Biaya layanan', 'Rp 0'),
              Kv('Metode', methodDisplay),
              const Divider(),
              Kv('Total', rp(activeOrder.fare), big: true),
            ])),
            const SizedBox(height: 14),
            Box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Metode Pembayaran', style: TextStyle(fontWeight: FontWeight.w700, color: deep)),
              const SizedBox(height: 10),
              ..._methods.map((m) {
                final active = m.$1 == _selectedId;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() {
                      _selectedId = m.$1;
                      _remoteMethodName = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFFEFF5FF) : bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active ? accent : line,
                          width: active ? 1.5 : 1,
                        ),
                      ),
                      child: Row(children: [
                        CircleAvatar(
                          backgroundColor: m.$4,
                          child: Icon(m.$5, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(m.$2, style: const TextStyle(fontWeight: FontWeight.w700, color: deep)),
                            Text(m.$3, style: const TextStyle(color: grey, fontSize: 12)),
                          ]),
                        ),
                        Icon(
                          active ? Icons.check_circle : Icons.radio_button_unchecked,
                          color: active ? accent : grey,
                        ),
                      ]),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 4),
              Row(children: [
                const CircleAvatar(backgroundColor: Color(0xFFC5D5E8), child: Icon(Icons.person, color: navy)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Penerima', style: TextStyle(color: grey, fontSize: 12)),
                    Text(driverName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
              ]),
            ])),
            const SizedBox(height: 24),
            Btn(
              'Konfirmasi & Selesaikan Perjalanan',
              _confirmAndFinish,
              loading: _saving,
            ),
          ]),
        ),
      ]),
    );
  }
}

Widget _detailGrid({String paymentMethod = 'GoPay'}) => Box(Column(children: [
      Kv('Jarak tempuh', '${activeOrder.km} km'),
      Kv('Durasi', '${activeOrder.minutes} menit'),
      Kv('Tarif', rp(activeOrder.fare)),
      Kv('Metode Pembayaran', paymentMethod),
      Kv('Pendapatan', rp(activeOrder.fare)),
    ]));

class SummaryPage extends StatelessWidget {
  final String orderCode;
  final String paymentMethod;
  const SummaryPage({
    super.key,
    this.orderCode = 'KYG-123456',
    this.paymentMethod = 'GoPay',
  });
  @override
  Widget build(BuildContext c) => Scaffold(
        body: Column(children: [
          const Header('Ringkasan perjalanan', back: false),
          Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: [
            const SizedBox(height: 12),
            const Icon(Icons.check_circle, size: 90, color: Color(0xFF2EB872)),
            const SizedBox(height: 8),
            const Text('Perjalanan Selesai!', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: deep)),
            const Text('Pembayaran telah dikonfirmasi & tercatat.', textAlign: TextAlign.center, style: TextStyle(color: grey)),
            const SizedBox(height: 10),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F7EE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Status: Lunas',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF2EB872)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _detailGrid(paymentMethod: paymentMethod),
            const SizedBox(height: 20),
            Btn('Kembali ke Beranda', () => home(c)),
            const SizedBox(height: 10),
            Btn(
              'Lihat Rincian Perjalanan',
              () => go(
                c,
                TripDetailPage(
                  orderCode: orderCode,
                  paymentMethod: paymentMethod,
                ),
              ),
              outline: true,
            ),
          ])),
        ]),
      );
}

class TripDetailPage extends StatelessWidget {
  final String orderCode;
  final String paymentMethod;
  const TripDetailPage({
    super.key,
    this.orderCode = 'KYG-123456',
    this.paymentMethod = 'GoPay',
  });
  @override
  Widget build(BuildContext c) => Scaffold(
        body: Column(children: [
          const Header('Rincian perjalanan'),
          Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Order #$orderCode',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: deep, fontSize: 16),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F7EE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Lunas',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF2EB872)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Box(RouteInfo(
              activeOrder.pickupCity.isEmpty
                  ? activeOrder.pickup
                  : '${activeOrder.pickup}\n${activeOrder.pickupCity}',
              activeOrder.destAddr.isEmpty
                  ? activeOrder.dest
                  : '${activeOrder.dest}\n${activeOrder.destAddr}',
            )),
            const SizedBox(height: 12),
            Box(Column(children: [
              Kv('Jarak tempuh', '${activeOrder.km} km'),
              Kv('Durasi', '${activeOrder.minutes} menit'),
              Kv('Tarif', rp(activeOrder.fare)),
              Kv('Metode Pembayaran', paymentMethod),
              Kv('Pendapatan', rp(activeOrder.fare)),
            ])),
            const SizedBox(height: 20),
            Btn('Selesai', () => home(c)),
          ])),
        ]),
      );
}

// ───────── Chat & Call ─────────
int _chatTimestampMillis(DocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data();
  for (final key in ['updatedAt', 'createdAt']) {
    final v = data?[key];
    if (v is Timestamp) return v.millisecondsSinceEpoch;
    if (v is DateTime) return v.millisecondsSinceEpoch;
  }
  return 0;
}

class ChatListPage extends StatefulWidget {
  final bool back;
  const ChatListPage({super.key, this.back = false});
  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  String q = '';
  bool _live = false;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatsSub;
  List<ChatSession> _remote = [];

  @override
  void initState() {
    super.initState();
    final fb = FirebaseService.instance;
    if (fb.isInitialized && fb.currentUid != null) {
      _live = true;
      _chatsSub = fb.watchChats()?.listen(
        _onChats,
        onError: (Object e) {
          debugPrint('[KuyGo Driver Chat] Listener gagal: $e');
          if (!mounted) return;
          setState(() {
            _live = false;
            ChatHistoryStore.instance.ensureSampleData();
          });
        },
      );
    } else {
      ChatHistoryStore.instance.ensureSampleData();
    }
  }

  @override
  void dispose() {
    _chatsSub?.cancel();
    super.dispose();
  }

  void _onChats(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final docs = snapshot.docs.toList()
      ..sort((a, b) => _chatTimestampMillis(b).compareTo(_chatTimestampMillis(a)));
    final sessions = <ChatSession>[];
    for (final doc in docs) {
      final d = doc.data();
      final lastMsg = (d['lastMessage'] ?? '').toString();
      final lastRole = d['lastSenderRole']?.toString() ?? 'passenger';
      final lastTime = (d['lastMessageTime'] ?? '').toString();
      final updated = d['updatedAt'];
      final createdAt = updated is Timestamp
          ? updated.toDate()
          : (updated is DateTime ? updated : DateTime.now());
      final passengerName = ((d['passengerName'] ?? '') as String).trim();
      sessions.add(ChatSession(
        id: doc.id,
        driverName: (d['driverName'] ?? '-').toString(),
        passengerName: passengerName.isEmpty ? 'Penumpang' : passengerName,
        vehicleInfo: (d['vehicleInfo'] ?? driverProfile.vehicleBrand).toString(),
        plateNumber: (d['plateNumber'] ?? driverProfile.plateNumber).toString(),
        route: (d['route'] ?? 'Rute belum diisi').toString(),
        createdAt: createdAt,
        messages: lastMsg.isEmpty
            ? []
            : [
                ChatMessage(
                  text: lastMsg,
                  isMe: lastRole == 'passenger',
                  time: lastTime,
                ),
              ],
      ));
    }
    if (!mounted) return;
    setState(() => _remote = sessions);
  }

  @override
  Widget build(BuildContext c) {
    final source = _live ? _remote : ChatHistoryStore.instance.sessions;
    final sessions = source.where((s) {
      final query = q.toLowerCase();
      return s.passengerName.toLowerCase().contains(query) ||
          s.route.toLowerCase().contains(query) ||
          s.lastMessagePreview.toLowerCase().contains(query);
    }).toList();

    return Column(children: [
      Header('Chat',
          sub: _live ? 'Chat real-time penumpang' : 'Pesan dari penumpang',
          back: widget.back),
      Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: InputDecoration(
                hintText: 'Cari nama atau rute...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: line)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: line))),
          )),
      Expanded(
          child: sessions.isEmpty
              ? Center(
                  child: Text(
                      _live ? 'Belum ada chat dari penumpang' : 'Belum ada pesan dari penumpang',
                      style: const TextStyle(color: grey)))
              : ListView.separated(
                  itemCount: sessions.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final s = sessions[i];
                    final unread = s.driverUnreadCount;
                    return ListTile(
                      onTap: () async {
                        await go(c, ChatRoomPage(s.passengerName, session: s));
                        if (mounted) setState(() {});
                      },
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      leading: Avatar(s.passengerName, r: 28),
                      title: Text(s.passengerName, style: const TextStyle(fontWeight: FontWeight.w700, color: deep)),
                      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.lastMessagePreview, maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text('● ${s.route}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: accent, fontSize: 12)),
                      ]),
                      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(s.lastMessageTime, style: const TextStyle(fontSize: 12, color: grey)),
                        if (unread > 0)
                          CircleAvatar(radius: 11, backgroundColor: accent, child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 11))),
                      ]),
                    );
                  },
                )),
    ]);
  }
}

class ChatRoomPage extends StatefulWidget {
  final String name;
  final ChatSession? session;
  const ChatRoomPage(this.name, {super.key, this.session});
  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final _t = TextEditingController();
  final _scroll = ScrollController();
  late final ChatSession _session;
  bool _live = false;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatSub;
  final List<ChatMessage> _remote = [];
  final List<ChatMessage> _pending = [];

  @override
  void initState() {
    super.initState();
    final store = ChatHistoryStore.instance;
    store.ensureSampleData();
    if (widget.session != null) {
      _session = widget.session!;
    } else {
      _session = store.createSession(
        driverName: driverName,
        passengerName: widget.name,
        vehicleInfo: driverProfile.vehicleBrand,
        plateNumber: driverProfile.plateNumber,
        route: '${activeOrder.pickup} ➔ ${activeOrder.dest}',
      );
    }
    final fb = FirebaseService.instance;
    if (fb.isInitialized && fb.currentUid != null) {
      _live = true;
      _chatSub = fb.watchChatMessages(_session.id)?.listen(
        _onMessages,
        onError: (Object e) {
          debugPrint('[KuyGo Driver Chat] Listener gagal: $e');
          if (mounted) setState(() => _live = false);
        },
      );
    }
  }

  @override
  void dispose() {
    _chatSub?.cancel();
    _t.dispose();
    _scroll.dispose();
    super.dispose();
  }

  int _msgMillis(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    for (final key in ['sentAt', 'createdAt']) {
      final v = data?[key];
      if (v is Timestamp) return v.millisecondsSinceEpoch;
      if (v is DateTime) return v.millisecondsSinceEpoch;
    }
    return doc.metadata.hasPendingWrites
        ? DateTime.now().millisecondsSinceEpoch
        : 0;
  }

  void _onMessages(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final docs = snapshot.docs.toList()
      ..sort((a, b) => _msgMillis(a).compareTo(_msgMillis(b)));
    final remote = <ChatMessage>[];
    final ids = <String>{};
    for (final doc in docs) {
      final data = doc.data();
      final text = (data['text'] ?? '').toString();
      if (text.isEmpty) continue;
      final role = data['senderRole']?.toString() ??
          (data['isMe'] == true ? 'passenger' : 'driver');
      final clientId = data['clientId'] as String?;
      if (clientId != null) ids.add(clientId);
      // Di app driver: pesan driver (isMe=false) di kanan, penumpang (isMe=true) di kiri
      remote.add(ChatMessage(
        text: text,
        isMe: role == 'passenger',
        time: (data['time'] ?? '').toString(),
        clientId: clientId,
      ));
    }
    if (!mounted) return;
    setState(() {
      _pending.removeWhere((m) => ids.contains(m.clientId));
      _remote
        ..clear()
        ..addAll(remote);
    });
    _scrollToBottom();
  }

  List<ChatMessage> get _messages =>
      _live ? [..._remote, ..._pending] : _session.messages;

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send() {
    final text = _t.text.trim();
    if (text.isEmpty) return;
    final now = DateTime.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final clientId = 'd${now.microsecondsSinceEpoch}';
    // isMe = false menandakan pesan dari driver
    final msg = ChatMessage(text: text, isMe: false, time: timeStr, clientId: clientId);
    setState(() {
      if (_live) {
        _pending.add(msg);
      } else {
        ChatHistoryStore.instance.addMessage(_session.id, msg);
      }
    });
    _t.clear();
    _scrollToBottom();

    if (_live) {
      ChatHistoryStore.instance.appendLocalMessage(_session.id, msg);
      unawaited(FirebaseService.instance.syncChatMessage(
        sessionId: _session.id,
        text: text,
        isPassenger: false,
        time: timeStr,
        clientId: clientId,
      ));
    }
  }

  @override
  Widget build(BuildContext c) {
    final msgs = _messages;
    return Scaffold(
      body: Column(children: [
        Header(widget.name,
            sub: '${_live ? 'Online' : 'Mode lokal'} • ${_session.route}',
            trailing: IconButton(
                onPressed: () => go(c, CallPage(widget.name)),
                icon: const CircleAvatar(backgroundColor: Color(0xFFCDD9F0), child: Icon(Icons.call, color: navy)))),
        Expanded(
            child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                itemCount: msgs.length,
                itemBuilder: (c, index) {
                  final m = msgs[index];
                  return Align(
                    // Di sisi driver: pesan driver (!m.isMe) di kanan, pesan penumpang (m.isMe) di kiri
                    alignment: !m.isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(c).size.width * .7),
                      decoration: BoxDecoration(
                          color: !m.isMe ? navy : Colors.white,
                          border: !m.isMe ? null : Border.all(color: line),
                          borderRadius: BorderRadius.circular(20)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(m.text, style: TextStyle(color: !m.isMe ? Colors.white : deep)),
                        Text(m.time, style: TextStyle(fontSize: 10, color: !m.isMe ? Colors.white70 : grey)),
                      ]),
                    ),
                  );
                })),
        SafeArea(
            child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
                child: TextField(
              controller: _t,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                  hintText: 'Tulis pesan...',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: line)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: line))),
            )),
            const SizedBox(width: 8),
            IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: navy),
                onPressed: _send,
                icon: const Icon(Icons.send, color: Colors.white)),
          ]),
        )),
      ]),
    );
  }
}

class CallPage extends StatelessWidget {
  final String name;
  final String phone;
  const CallPage(this.name, {super.key, this.phone = ''});

  String _toWaNumber(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0')) return '62${digits.substring(1)}';
    if (digits.startsWith('62')) return digits;
    return digits;
  }

  Future<void> _dial(BuildContext c) async {
    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.isEmpty) {
      toast(c, 'Nomor HP penumpang belum tersedia.');
      return;
    }
    final ok = await launchUrl(
      Uri(scheme: 'tel', path: cleaned),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && c.mounted) toast(c, 'Tidak dapat membuka aplikasi Telepon.');
  }

  Future<void> _openWa(BuildContext c) async {
    final wa = _toWaNumber(phone);
    if (wa.isEmpty) {
      toast(c, 'Nomor HP penumpang belum tersedia.');
      return;
    }
    final ok = await launchUrl(
      Uri.parse('https://wa.me/$wa'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && c.mounted) toast(c, 'Tidak dapat membuka WhatsApp.');
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          Header('Hubungi Penumpang', sub: name),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Avatar(name, r: 58),
                  const SizedBox(height: 16),
                  Text(name,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w700, color: deep)),
                  const SizedBox(height: 6),
                  Text(
                    phone.isEmpty ? 'Nomor HP belum diisi penumpang' : phone,
                    style: const TextStyle(color: grey, fontSize: 15),
                  ),
                  const SizedBox(height: 32),
                  Btn('Telepon Biasa', () => _dial(c)),
                  const SizedBox(height: 12),
                  Btn('Hubungi via WhatsApp', () => _openWa(c), outline: true),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: phone));
                        toast(c, 'Nomor penumpang disalin: $phone');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18, color: navy),
                      label: const Text('Salin Nomor HP',
                          style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ]),
      );
}

// ───────── Riwayat & Pendapatan ─────────
const _orders = [
  ('Universitas Malikussaleh', 'Ayam Celup', 12000, '07 Oktober, 14:40'),
  ('Jl. Diponegoro No. 8', 'Jl. Campaha No. 3', 22000, '06 Oktober, 14:20'),
  ('Jl. Karya No. 5', 'Jl. Agus Salim No. 10', 16000, '05 Oktober, 10:15'),
  ('Jl. Rantau No. 7', 'Jl. Pelangi No. 12', 20000, '04 Oktober, 16:45'),
];

class HistoryPage extends StatefulWidget {
  final bool back;
  const HistoryPage({super.key, this.back = true});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  static const tabs = ['Semua', 'Selesai', 'Diproses', 'Dibatalkan'];
  int t = 0;
  bool _loading = true;
  List<(String, String, int, String, String)> _items = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_loadHistory());
  }

  Future<void> _loadHistory() async {
    final fb = FirebaseService.instance;
    final uid = fb.currentUid;
    if (!fb.isInitialized || fb.firestore == null || uid == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _items = _orders
            .map((o) => (o.$1, o.$2, o.$3, o.$4, 'completed'))
            .toList();
      });
      return;
    }

    try {
      final snap = await fb.firestore!
          .collection('orders')
          .where('driverUid', isEqualTo: uid)
          .get();
      final rows = <(String, String, int, String, String, int)>[];
      for (final doc in snap.docs) {
        final d = doc.data();
        final pickup = (d['pickupTitle'] ?? '-').toString();
        final dest = (d['destinationTitle'] ?? '-').toString();
        final fare = _parseRupiah((d['fareText'] ?? '0').toString());
        final status = (d['status'] ?? 'completed').toString();
        var millis = 0;
        var label = (d['orderCode'] ?? doc.id).toString();
        final ts = d['updatedAt'] ?? d['createdAt'];
        if (ts is Timestamp) {
          final dt = ts.toDate().toLocal();
          millis = dt.millisecondsSinceEpoch;
          final hh = dt.hour.toString().padLeft(2, '0');
          final mm = dt.minute.toString().padLeft(2, '0');
          label = '${dt.day}/${dt.month}/${dt.year} • $hh:$mm';
        }
        rows.add((pickup, dest, fare, label, status, millis));
      }
      rows.sort((a, b) => b.$6.compareTo(a.$6));
      if (!mounted) return;
      setState(() {
        _loading = false;
        _items = rows.map((r) => (r.$1, r.$2, r.$3, r.$4, r.$5)).toList();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _items = _orders
            .map((o) => (o.$1, o.$2, o.$3, o.$4, 'completed'))
            .toList();
      });
    }
  }

  List<(String, String, int, String, String)> get _filtered {
    if (t == 0) return _items;
    if (t == 1) return _items.where((o) => o.$5 == 'completed').toList();
    if (t == 2) {
      return _items
          .where((o) =>
              o.$5 == 'accepted' ||
              o.$5 == 'on_trip' ||
              o.$5 == 'arrived' ||
              o.$5 == 'searching')
          .toList();
    }
    return _items.where((o) => o.$5 == 'cancelled').toList();
  }

  (String, Color) _statusBadge(String status) {
    switch (status) {
      case 'completed':
        return ('Selesai', const Color(0xFF2EB872));
      case 'cancelled':
        return ('Dibatalkan', red);
      case 'accepted':
      case 'on_trip':
      case 'arrived':
        return ('Diproses', accent);
      default:
        return ('Menunggu', grey);
    }
  }

  @override
  Widget build(BuildContext c) {
    final list = _filtered;
    return Scaffold(
      body: Column(children: [
        Header('Riwayat order', back: widget.back),
        SizedBox(
            height: 56,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), children: [
              for (var i = 0; i < tabs.length; i++)
                Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(tabs[i]),
                      selected: t == i,
                      selectedColor: navy,
                      labelStyle: TextStyle(color: t == i ? Colors.white : navy),
                      showCheckmark: false,
                      onSelected: (_) => setState(() => t = i),
                    )),
            ])),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadHistory,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                    ? ListView(children: [
                        const SizedBox(height: 80),
                        Center(
                          child: Text(
                            t == 0
                                ? 'Belum ada riwayat order.'
                                : 'Belum ada perjalanan pada kategori ${tabs[t].toLowerCase()}.',
                            style: const TextStyle(color: grey),
                          ),
                        ),
                      ])
                    : ListView(padding: const EdgeInsets.all(16), children: [
                        for (final o in list)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Box(Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('${o.$1} → ${o.$2}', style: const TextStyle(fontWeight: FontWeight.w600, color: deep)),
                                  const SizedBox(height: 4),
                                  Text(o.$4, style: const TextStyle(color: grey, fontSize: 12)),
                                ]),
                              ),
                              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                Text(rp(o.$3), style: const TextStyle(fontWeight: FontWeight.w700, color: navy)),
                                Text(
                                  _statusBadge(o.$5).$1,
                                  style: TextStyle(color: _statusBadge(o.$5).$2, fontSize: 12),
                                ),
                              ]),
                            ])),
                          ),
                      ]),
          ),
        ),
      ]),
    );
  }
}

int _parseRupiah(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  return int.tryParse(digits) ?? 0;
}

class EarningsPage extends StatefulWidget {
  const EarningsPage({super.key});
  @override
  State<EarningsPage> createState() => _EarningsPageState();
}

class _FinanceEntry {
  final String id;
  final String label;
  final String subtitle;
  final int amount;
  final int millis;
  final bool isExpense;
  final Map<String, dynamic>? rawExpense;

  const _FinanceEntry({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.amount,
    required this.millis,
    required this.isExpense,
    this.rawExpense,
  });
}

class _ChartBucket {
  final String label;
  final String shortLabel;
  int income = 0;
  int expense = 0;

  _ChartBucket({
    required this.label,
    required this.shortLabel,
  });
}

class _EarningsPageState extends State<EarningsPage> {
  bool _loading = true;
  bool _fromFirestore = false;
  int _totalIncome = 0;
  int _totalExpense = 0;
  int _orderCount = 0;
  int _chartPeriod = 0; // 0: Harian, 1: Mingguan, 2: Bulanan
  int _filterIndex = 0; // 0: Semua, 1: Pendapatan, 2: Pengeluaran
  int? _selectedBarIndex;

  List<_FinanceEntry> _incomeEntries = const [];
  List<_FinanceEntry> _expenseEntries = const [];
  List<Map<String, dynamic>> _rawExpenses = const [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _paymentsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _expensesSub;

  @override
  void initState() {
    super.initState();
    _listenRealtimeFinance();
  }

  @override
  void dispose() {
    _paymentsSub?.cancel();
    _expensesSub?.cancel();
    super.dispose();
  }

  String _formatMillis(int millis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year} • $hh:$mm';
  }

  void _listenRealtimeFinance() {
    _paymentsSub?.cancel();
    _expensesSub?.cancel();

    final fb = FirebaseService.instance;
    final uid = fb.currentUid;
    if (!fb.isInitialized || fb.firestore == null || uid == null) {
      setState(() {
        _loading = false;
        _fromFirestore = false;
        _incomeEntries = const [];
        _expenseEntries = const [];
        _totalIncome = 0;
        _totalExpense = 0;
        _orderCount = 0;
      });
      return;
    }

    _paymentsSub = fb.firestore!
        .collection('payments')
        .where('driverUid', isEqualTo: uid)
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      final list = <_FinanceEntry>[];
      var sum = 0;
      for (final doc in snap.docs) {
        final d = doc.data();
        final amount = _parseRupiah((d['totalAmount'] ?? '0').toString());
        sum += amount;
        final method = (d['methodName'] ?? 'Pembayaran').toString();
        final orderId = (d['orderId'] ?? doc.id).toString();
        final ts = d['paidAt'];
        final millis = ts is Timestamp
            ? ts.toDate().toLocal().millisecondsSinceEpoch
            : DateTime.now().millisecondsSinceEpoch;
        final dateLabel = ts is Timestamp ? _formatMillis(millis) : orderId;
        list.add(_FinanceEntry(
          id: doc.id,
          label: dateLabel,
          subtitle: '$method • #$orderId',
          amount: amount,
          millis: millis,
          isExpense: false,
        ));
      }
      list.sort((a, b) => b.millis.compareTo(a.millis));
      setState(() {
        _loading = false;
        _fromFirestore = true;
        _incomeEntries = list;
        _totalIncome = sum;
        _orderCount = list.length;
      });
    }, onError: (_) {
      if (mounted) setState(() => _loading = false);
    });

    _expensesSub = fb.firestore!
        .collection('drivers')
        .doc(uid)
        .snapshots()
        .listen((doc) {
      if (!mounted) return;
      final rawList = doc.data()?['expenses'];
      final parsedRaw = <Map<String, dynamic>>[];
      final list = <_FinanceEntry>[];
      var sum = 0;
      if (rawList is List) {
        for (final item in rawList) {
          if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            parsedRaw.add(map);
            final amount = (map['amount'] is num)
                ? (map['amount'] as num).toInt()
                : _parseRupiah((map['amount'] ?? '0').toString());
            sum += amount;
            final millis = (map['millis'] is num)
                ? (map['millis'] as num).toInt()
                : DateTime.now().millisecondsSinceEpoch;
            final category = (map['category'] ?? 'Operasional').toString();
            final note = (map['note'] ?? '').toString().trim();
            list.add(_FinanceEntry(
              id: (map['id'] ?? '$millis').toString(),
              label: _formatMillis(millis),
              subtitle: note.isEmpty ? category : '$category • $note',
              amount: amount,
              millis: millis,
              isExpense: true,
              rawExpense: map,
            ));
          }
        }
      }
      list.sort((a, b) => b.millis.compareTo(a.millis));
      setState(() {
        _loading = false;
        _fromFirestore = true;
        _rawExpenses = parsedRaw;
        _expenseEntries = list;
        _totalExpense = sum;
      });
    }, onError: (_) {});
  }

  Future<void> _refreshAll() async {
    _listenRealtimeFinance();
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  List<_ChartBucket> _buildPeriodBuckets() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (_chartPeriod == 0) {
      // Harian: 7 hari terakhir
      const dayNames = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
      final buckets = <_ChartBucket>[];
      final byKey = <String, _ChartBucket>{};
      for (var i = 6; i >= 0; i--) {
        final d = today.subtract(Duration(days: i));
        final key = '${d.year}-${d.month}-${d.day}';
        final fullLabel = i == 0
            ? 'Hari ini (${d.day}/${d.month})'
            : '${dayNames[d.weekday % 7]} ${d.day}/${d.month}';
        final shortLabel = i == 0 ? 'Kini' : dayNames[d.weekday % 7];
        final b = _ChartBucket(label: fullLabel, shortLabel: shortLabel);
        buckets.add(b);
        byKey[key] = b;
      }
      for (final e in _incomeEntries) {
        final dt = DateTime.fromMillisecondsSinceEpoch(e.millis).toLocal();
        byKey['${dt.year}-${dt.month}-${dt.day}']?.income += e.amount;
      }
      for (final e in _expenseEntries) {
        final dt = DateTime.fromMillisecondsSinceEpoch(e.millis).toLocal();
        byKey['${dt.year}-${dt.month}-${dt.day}']?.expense += e.amount;
      }
      return buckets;
    }

    if (_chartPeriod == 1) {
      // Mingguan: 4 minggu terakhir (Senin - Minggu)
      final startOfThisWeek = today.subtract(Duration(days: today.weekday - 1));
      final buckets = <_ChartBucket>[];
      final weekStarts = <DateTime>[];
      for (var w = 3; w >= 0; w--) {
        final start = startOfThisWeek.subtract(Duration(days: w * 7));
        final end = start.add(const Duration(days: 6));
        weekStarts.add(start);
        final fullLabel = w == 0
            ? 'Minggu Ini (${start.day}/${start.month}-${end.day}/${end.month})'
            : '${start.day}/${start.month} - ${end.day}/${end.month}';
        final shortLabel = w == 0 ? 'Mgg Ini' : 'Mgg -$w';
        buckets.add(_ChartBucket(label: fullLabel, shortLabel: shortLabel));
      }
      for (final e in _incomeEntries) {
        final dt = DateTime.fromMillisecondsSinceEpoch(e.millis).toLocal();
        final dayOnly = DateTime(dt.year, dt.month, dt.day);
        for (var i = 0; i < weekStarts.length; i++) {
          final start = weekStarts[i];
          final end = start.add(const Duration(days: 7));
          if (!dayOnly.isBefore(start) && dayOnly.isBefore(end)) {
            buckets[i].income += e.amount;
            break;
          }
        }
      }
      for (final e in _expenseEntries) {
        final dt = DateTime.fromMillisecondsSinceEpoch(e.millis).toLocal();
        final dayOnly = DateTime(dt.year, dt.month, dt.day);
        for (var i = 0; i < weekStarts.length; i++) {
          final start = weekStarts[i];
          final end = start.add(const Duration(days: 7));
          if (!dayOnly.isBefore(start) && dayOnly.isBefore(end)) {
            buckets[i].expense += e.amount;
            break;
          }
        }
      }
      return buckets;
    }

    // Bulanan: 6 bulan terakhir
    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final buckets = <_ChartBucket>[];
    final byMonthKey = <String, _ChartBucket>{};
    for (var m = 5; m >= 0; m--) {
      final d = DateTime(now.year, now.month - m, 1);
      final key = '${d.year}-${d.month}';
      final mName = monthNames[d.month - 1];
      final b = _ChartBucket(
        label: m == 0 ? 'Bulan Ini ($mName ${d.year})' : '$mName ${d.year}',
        shortLabel: mName,
      );
      buckets.add(b);
      byMonthKey[key] = b;
    }
    for (final e in _incomeEntries) {
      final dt = DateTime.fromMillisecondsSinceEpoch(e.millis).toLocal();
      byMonthKey['${dt.year}-${dt.month}']?.income += e.amount;
    }
    for (final e in _expenseEntries) {
      final dt = DateTime.fromMillisecondsSinceEpoch(e.millis).toLocal();
      byMonthKey['${dt.year}-${dt.month}']?.expense += e.amount;
    }
    return buckets;
  }

  Future<void> _saveExpense({
    required String category,
    required int amount,
    required String note,
  }) async {
    final fb = FirebaseService.instance;
    final uid = fb.currentUid;
    if (!fb.isInitialized || fb.firestore == null || uid == null) return;
    final nowMillis = DateTime.now().millisecondsSinceEpoch;
    final entry = <String, dynamic>{
      'id': 'exp_$nowMillis',
      'category': category,
      'amount': amount,
      'note': note.trim(),
      'millis': nowMillis,
    };
    final updated = [..._rawExpenses, entry];
    await fb.firestore!
        .collection('drivers')
        .doc(uid)
        .set({'expenses': updated}, SetOptions(merge: true));
  }

  Future<void> _deleteExpense(String expenseId) async {
    final fb = FirebaseService.instance;
    final uid = fb.currentUid;
    if (!fb.isInitialized || fb.firestore == null || uid == null) return;
    final updated = _rawExpenses
        .where((e) => (e['id'] ?? '').toString() != expenseId)
        .toList();
    await fb.firestore!
        .collection('drivers')
        .doc(uid)
        .set({'expenses': updated}, SetOptions(merge: true));
  }

  void _showAddExpenseSheet() {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    var category = 'Bensin / BBM';
    const categories = [
      'Bensin / BBM',
      'Servis / Oli',
      'Parkir / Tol',
      'Pulsa / Kuota',
      'Makan / Minum',
      'Lainnya',
    ];
    var saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Catat Pengeluaran Driver',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: deep),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tersimpan real-time ke database Firebase untuk menghitung pendapatan bersih.',
                style: TextStyle(fontSize: 12, color: grey),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categories.map((cat) {
                  final active = cat == category;
                  return ChoiceChip(
                    label: Text(cat, style: TextStyle(fontSize: 12, color: active ? Colors.white : deep)),
                    selected: active,
                    selectedColor: navy,
                    showCheckmark: false,
                    onSelected: (_) => setModalState(() => category = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Nominal Pengeluaran (Rp)',
                  hintText: 'Contoh: 25000',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'Contoh: Pertalite penuh',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              Btn(
                'Simpan Pengeluaran',
                () async {
                  if (saving) return;
                  final amount = int.tryParse(amountCtrl.text.trim()) ?? 0;
                  if (amount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Masukkan nominal pengeluaran yang valid.')),
                    );
                    return;
                  }
                  setModalState(() => saving = true);
                  await _saveExpense(
                    category: category,
                    amount: amount,
                    note: noteCtrl.text,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                loading: saving,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _compactRp(int val) {
    if (val >= 1000000) {
      return '${(val / 1000000).toStringAsFixed(1)}jt';
    }
    if (val >= 1000) {
      return '${(val / 1000).round()}rb';
    }
    return '$val';
  }

  @override
  Widget build(BuildContext c) {
    final netIncome = _totalIncome - _totalExpense;
    final buckets = _buildPeriodBuckets();
    var maxBar = 10000;
    var periodIncomeTotal = 0;
    var periodExpenseTotal = 0;
    for (final b in buckets) {
      if (b.income > maxBar) maxBar = b.income;
      if (b.expense > maxBar) maxBar = b.expense;
      periodIncomeTotal += b.income;
      periodExpenseTotal += b.expense;
    }

    final combined = <_FinanceEntry>[
      if (_filterIndex != 2) ..._incomeEntries,
      if (_filterIndex != 1) ..._expenseEntries,
    ]..sort((a, b) => b.millis.compareTo(a.millis));

    final selectedBucket = (_selectedBarIndex != null &&
            _selectedBarIndex! >= 0 &&
            _selectedBarIndex! < buckets.length)
        ? buckets[_selectedBarIndex!]
        : buckets.last;

    final chartTitle = _chartPeriod == 0
        ? 'Grafik Harian (7 Hari)'
        : _chartPeriod == 1
            ? 'Grafik Mingguan (4 Minggu)'
            : 'Grafik Bulanan (6 Bulan)';

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExpenseSheet,
        backgroundColor: navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Catat Pengeluaran', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Column(children: [
        const Header('Pendapatan & Pengeluaran'),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refreshAll,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
              // ── Kartu Ringkasan Bersih ──
              Box(Column(children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _fromFirestore ? const Color(0xFF2EB872) : Colors.amber,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _fromFirestore
                          ? 'Pendapatan Bersih (Real-Time Firestore)'
                          : 'Belum terhubung ke Firebase',
                      style: const TextStyle(color: grey, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _loading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: CircularProgressIndicator(),
                      )
                    : Text(
                        netIncome < 0 ? '-${rp(netIncome.abs())}' : rp(netIncome),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: netIncome < 0 ? red : navy,
                        ),
                      ),
                const Divider(height: 24),
                Row(children: [
                  Expanded(
                    child: Column(children: [
                      const Text('Pendapatan', style: TextStyle(color: grey, fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(
                        rp(_totalIncome),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF2EB872), fontSize: 14),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 30, child: VerticalDivider()),
                  Expanded(
                    child: Column(children: [
                      const Text('Pengeluaran', style: TextStyle(color: grey, fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(
                        rp(_totalExpense),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, color: red, fontSize: 14),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 30, child: VerticalDivider()),
                  Expanded(
                    child: Column(children: [
                      const Text('Order', style: TextStyle(color: grey, fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(
                        '$_orderCount',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: deep, fontSize: 14),
                      ),
                    ]),
                  ),
                ]),
              ])),

              const SizedBox(height: 14),

              // ── Grafik Pendapatan vs Pengeluaran (Harian / Mingguan / Bulanan) ──
              Box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        chartTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, color: deep, fontSize: 15),
                      ),
                    ),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: const Color(0xFF2EB872), borderRadius: BorderRadius.circular(3))),
                      const SizedBox(width: 4),
                      const Text('Masuk', style: TextStyle(fontSize: 11, color: grey)),
                      const SizedBox(width: 10),
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: red, borderRadius: BorderRadius.circular(3))),
                      const SizedBox(width: 4),
                      const Text('Keluar', style: TextStyle(fontSize: 11, color: grey)),
                    ]),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: i < 2 ? 6 : 0),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() {
                              _chartPeriod = i;
                              _selectedBarIndex = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: _chartPeriod == i ? navy : bg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                ['Harian', 'Mingguan', 'Bulanan'][i],
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _chartPeriod == i ? Colors.white : navy,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              selectedBucket.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: deep),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '+${rp(selectedBucket.income)}  |  -${rp(selectedBucket.expense)}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: navy),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Total periode: +${rp(periodIncomeTotal)} • -${rp(periodExpenseTotal)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: grey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 150,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Skala Y
                      SizedBox(
                        width: 40,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_compactRp(maxBar), style: const TextStyle(fontSize: 10, color: grey)),
                            Text(_compactRp(maxBar ~/ 2), style: const TextStyle(fontSize: 10, color: grey)),
                            const Padding(
                              padding: EdgeInsets.only(bottom: 20),
                              child: Text('0', style: TextStyle(fontSize: 10, color: grey)),
                            ),
                          ],
                        ),
                      ),
                      // Bar Berpasangan (Harian / Mingguan / Bulanan)
                      for (var i = 0; i < buckets.length; i++)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedBarIndex = i),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    decoration: BoxDecoration(
                                      color: _selectedBarIndex == i
                                          ? navy.withValues(alpha: 0.06)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        AnimatedContainer(
                                          duration: const Duration(milliseconds: 300),
                                          width: buckets.length <= 4 ? 14 : 10,
                                          height: buckets[i].income == 0
                                              ? 4
                                              : (buckets[i].income / maxBar * 112).clamp(6.0, 112.0),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF2EB872),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                        const SizedBox(width: 3),
                                        AnimatedContainer(
                                          duration: const Duration(milliseconds: 300),
                                          width: buckets.length <= 4 ? 14 : 10,
                                          height: buckets[i].expense == 0
                                              ? 4
                                              : (buckets[i].expense / maxBar * 112).clamp(6.0, 112.0),
                                          decoration: BoxDecoration(
                                            color: red,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  buckets[i].shortLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: (i == buckets.length - 1 || _selectedBarIndex == i)
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: (i == buckets.length - 1 || _selectedBarIndex == i) ? navy : grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ])),

              const SizedBox(height: 16),

              // ── Filter Riwayat Transaksi ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Riwayat Keuangan',
                    style: TextStyle(fontWeight: FontWeight.w700, color: deep, fontSize: 16),
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (var i = 0; i < 3; i++)
                        ChoiceChip(
                          label: Text(['Semua', 'Masuk', 'Keluar'][i], style: TextStyle(fontSize: 11, color: _filterIndex == i ? Colors.white : navy)),
                          selected: _filterIndex == i,
                          selectedColor: navy,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => setState(() => _filterIndex = i),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!_loading && combined.isEmpty)
                const Box(
                  Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Text(
                        'Belum ada transaksi pendapatan atau pengeluaran.\nSelesaikan order atau catat pengeluaran di tombol kanan bawah.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: grey),
                      ),
                    ),
                  ),
                )
              else
                for (final e in combined)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Box(
                      Row(children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: e.isExpense
                              ? const Color(0xFFFFEBEE)
                              : const Color(0xFFE6F7EE),
                          child: Icon(
                            e.isExpense ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                            size: 18,
                            color: e.isExpense ? red : const Color(0xFF2EB872),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600, color: deep),
                              ),
                              Text(e.label, style: const TextStyle(color: grey, fontSize: 12)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${e.isExpense ? '-' : '+'}${rp(e.amount)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: e.isExpense ? red : const Color(0xFF2EB872),
                          ),
                        ),
                        if (e.isExpense) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: grey),
                            tooltip: 'Hapus pengeluaran',
                            onPressed: () => unawaited(_deleteExpense(e.id)),
                          ),
                        ],
                      ]),
                      pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ───────── Profil ─────────
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Widget _item(IconData i, String t, VoidCallback tap) => ListTile(
      leading: Icon(i, color: navy),
      title: Text(t, style: const TextStyle(fontWeight: FontWeight.w600, color: deep)),
      trailing: const Icon(Icons.chevron_right, color: grey),
      onTap: tap);

  void _showDocumentsModal() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Berkas Kendaraan & Legalitas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: deep)),
              const SizedBox(height: 14),
              _VehiclePreviewCard(
                category: driverProfile.vehicleCategory,
                brand: driverProfile.vehicleBrand,
                plate: driverProfile.plateNumber,
                photoName: driverProfile.vehiclePhotoName,
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(backgroundColor: Color(0xFFD9F3E5), child: Icon(Icons.description_outlined, color: Color(0xFF2EB872))),
                title: Text('STNK • ${driverProfile.stnkNumber}', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('File: ${driverProfile.stnkPhotoName}'),
                trailing: const Text('Terunggah', style: TextStyle(color: Color(0xFF2EB872), fontWeight: FontWeight.w700, fontSize: 12)),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(backgroundColor: Color(0xFFD9F3E5), child: Icon(Icons.credit_card_rounded, color: Color(0xFF2EB872))),
                title: Text('${driverProfile.isMotor ? 'SIM C' : 'SIM A'} • ${driverProfile.simNumber}', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('File: ${driverProfile.simPhotoName}'),
                trailing: const Text('Terunggah', style: TextStyle(color: Color(0xFF2EB872), fontWeight: FontWeight.w700, fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) => Column(children: [
        const Header('Profil Driver', back: false),
        Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
          // ── Kartu Ringkasan Utama ──
          Box(Column(children: [
            Avatar(
              driverProfile.name,
              r: 44,
              image: driverProfile.avatarImage,
            ),
            const SizedBox(height: 10),
            Text(driverProfile.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: deep)),
            const SizedBox(height: 2),
            Text(driverProfile.bio, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: grey)),
            const SizedBox(height: 8),
            _DriverProfileLiveRating(onTap: () => _showDriverReviewsSheet(c)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: const Color(0xFFD9F3E5), borderRadius: BorderRadius.circular(20)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.verified_rounded, color: Color(0xFF2EB872), size: 14),
                    SizedBox(width: 4),
                    Text('Dokumen Lengkap', style: TextStyle(color: Color(0xFF2EB872), fontSize: 11, fontWeight: FontWeight.w700)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: navy.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    '${driverProfile.vehicleCategory} • ${driverProfile.plateNumber}',
                    style: const TextStyle(color: navy, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ])),

          const SizedBox(height: 14),

          // ── Kartu Data Diri ──
          Box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Data Diri Driver', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: deep)),
            const Divider(height: 20),
            Kv('Nomor HP', driverProfile.phone),
            Kv('Email', driverProfile.email),
            Kv('Tanggal Lahir', driverProfile.birthDateFormatted),
            Kv('Alamat', driverProfile.address),
          ])),

          const SizedBox(height: 14),

          // ── Kartu Kendaraan & Dokumen Legalitas ──
          Box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Kendaraan & Legalitas', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: deep)),
              GestureDetector(
                onTap: _showDocumentsModal,
                child: const Text('Lihat Foto', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
              ),
            ]),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _showDocumentsModal,
              child: _VehiclePreviewCard(
                category: driverProfile.vehicleCategory,
                brand: driverProfile.vehicleBrand,
                plate: driverProfile.plateNumber,
                photoName: driverProfile.vehiclePhotoName,
              ),
            ),
            const SizedBox(height: 12),
            Kv('Jenis Kendaraan', driverProfile.vehicleLabel),
            Kv('Merek / Tipe', driverProfile.vehicleBrand),
            Kv('Plat Kendaraan', driverProfile.plateNumber),
            Kv('No. STNK', driverProfile.stnkNumber),
            Kv('Lampiran STNK', driverProfile.stnkPhotoName),
            Kv(driverProfile.isMotor ? 'No. SIM C' : 'No. SIM A', driverProfile.simNumber),
            Kv('Lampiran SIM', driverProfile.simPhotoName),
          ])),

          const SizedBox(height: 14),

          // ── Menu Pengaturan & Akun ──
          Box(
              Column(children: [
                _item(Icons.person, 'Edit Profil Driver', () async {
                  await go(c, const EditProfilePage());
                  if (mounted) setState(() {});
                }),
                _item(Icons.history, 'Riwayat Order', () => go(c, const HistoryPage())),
                _item(Icons.account_balance_wallet_outlined, 'Dompet', () => go(c, const EarningsPage())),
                _item(Icons.settings_outlined, 'Pengaturan Driver', () {
                  showModalBottomSheet(
                    context: c,
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    builder: (ctx) => Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Pengaturan Driver', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: deep)),
                          const SizedBox(height: 12),
                          const ListTile(
                            leading: Icon(Icons.bolt, color: accent),
                            title: Text('Terima Order Otomatis (Auto Accept)'),
                            subtitle: Text('Aktif • Siap terima pesanan UNIMAL'),
                          ),
                          const ListTile(
                            leading: Icon(Icons.volume_up, color: navy),
                            title: Text('Suara & Nada Dering Pesanan'),
                            subtitle: Text('Volume Maksimal'),
                          ),
                          ListTile(
                            leading: const Icon(Icons.language, color: navy),
                            title: const Text('Bahasa'),
                            subtitle: const Text('Bahasa Indonesia'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => toast(c, 'Bahasa: Indonesia'),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                _item(Icons.swap_horiz, 'Beralih ke Penumpang', () => Navigator.of(c, rootNavigator: true).maybePop()),
                _item(Icons.logout, 'Keluar', () async {
                  await FirebaseService.instance.signOut();
                  if (!c.mounted) return;
                  Navigator.pushAndRemoveUntil(c, MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false);
                }),
              ]),
              pad: const EdgeInsets.symmetric(vertical: 6)),
        ])),
      ]);
}

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _k = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _brandCtrl;
  late final TextEditingController _plateCtrl;
  late final TextEditingController _stnkCtrl;
  late final TextEditingController _simCtrl;

  late int _birthDay;
  late String _birthMonth;
  late int _birthYear;
  late String _vehicleCategory;
  late String _vehiclePhotoName;
  late String _stnkPhotoName;
  late String _simPhotoName;
  Uint8List? _vehiclePhotoBytes;
  Uint8List? _stnkPhotoBytes;
  Uint8List? _simPhotoBytes;

  String? _birthError;
  late String _originalEmail;

  @override
  void initState() {
    super.initState();
    _originalEmail = driverProfile.email;
    _nameCtrl = TextEditingController(text: driverProfile.name);
    _bioCtrl = TextEditingController(text: driverProfile.bio);
    _phoneCtrl = TextEditingController(text: driverProfile.phone);
    _emailCtrl = TextEditingController(text: driverProfile.email);
    _addressCtrl = TextEditingController(text: driverProfile.address);
    _brandCtrl = TextEditingController(text: driverProfile.vehicleBrand);
    _plateCtrl = TextEditingController(text: driverProfile.plateNumber);
    _stnkCtrl = TextEditingController(text: driverProfile.stnkNumber);
    _simCtrl = TextEditingController(text: driverProfile.simNumber);

    _birthDay = driverProfile.birthDay;
    _birthMonth = driverProfile.birthMonth;
    _birthYear = driverProfile.birthYear;
    _vehicleCategory = driverProfile.vehicleCategory;
    _vehiclePhotoName = driverProfile.vehiclePhotoName;
    _stnkPhotoName = driverProfile.stnkPhotoName;
    _simPhotoName = driverProfile.simPhotoName;
    _profilePhotoBase64 = driverProfile.photoBase64;
  }

  String? _profilePhotoBase64;
  bool _removeProfilePhoto = false;

  Future<void> _pickProfilePhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _profilePhotoBase64 = base64Encode(bytes);
        _removeProfilePhoto = false;
      });
      toast(context, 'Foto dipilih! Tekan Simpan untuk menyimpan ke Firebase.');
    } catch (e) {
      if (!mounted) return;
      toast(context, 'Gagal membuka foto: $e');
    }
  }

  void _showProfilePhotoModal() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Ganti Foto Profil Driver',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: deep),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE8F0FE),
                child: Icon(Icons.camera_alt_rounded, color: navy),
              ),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.pop(ctx);
                _pickProfilePhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE8F0FE),
                child: Icon(Icons.photo_library_rounded, color: accent),
              ),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(ctx);
                _pickProfilePhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFFEBEB),
                child: Icon(Icons.delete_outline_rounded, color: red),
              ),
              title: const Text('Hapus Foto Profil', style: TextStyle(color: red)),
              onTap: () {
                Navigator.pop(ctx);
                setState(() {
                  _profilePhotoBase64 = null;
                  _removeProfilePhoto = true;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  ImageProvider? _editingAvatarImage() {
    if (_profilePhotoBase64 != null && _profilePhotoBase64!.isNotEmpty) {
      try {
        return MemoryImage(base64Decode(_profilePhotoBase64!));
      } catch (_) {}
    }
    if (!_removeProfilePhoto &&
        driverProfile.photoUrl != null &&
        driverProfile.photoUrl!.isNotEmpty) {
      return NetworkImage(driverProfile.photoUrl!);
    }
    return null;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _brandCtrl.dispose();
    _plateCtrl.dispose();
    _stnkCtrl.dispose();
    _simCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final validDate = _isValidCalendarDate(_birthDay, _birthMonth, _birthYear);
    setState(() {
      _birthError = validDate ? null : 'Tanggal lahir tidak valid pada kalender';
    });

    if (!_k.currentState!.validate() || !validDate) {
      toast(context, 'Periksa kembali kelengkapan data Anda');
      return;
    }

    driverProfile
      ..name = _nameCtrl.text.trim()
      ..bio = _bioCtrl.text.trim()
      ..phone = _phoneCtrl.text.trim()
      ..email = _emailCtrl.text.trim()
      ..address = _addressCtrl.text.trim()
      ..birthDay = _birthDay
      ..birthMonth = _birthMonth
      ..birthYear = _birthYear
      ..vehicleCategory = _vehicleCategory
      ..vehicleBrand = _brandCtrl.text.trim()
      ..plateNumber = _plateCtrl.text.trim().toUpperCase()
      ..stnkNumber = _stnkCtrl.text.trim().toUpperCase()
      ..simNumber = _simCtrl.text.trim()
      ..vehiclePhotoName = _vehiclePhotoName
      ..stnkPhotoName = _stnkPhotoName
      ..simPhotoName = _simPhotoName
      ..photoBase64 = _removeProfilePhoto ? null : _profilePhotoBase64;
    if (_removeProfilePhoto) driverProfile.photoUrl = null;

    final uid = FirebaseService.instance.currentUid;
    final docUrls = await _uploadDriverDocs(
      vehicleBytes: _vehiclePhotoBytes,
      stnkBytes: _stnkPhotoBytes,
      simBytes: _simPhotoBytes,
    );
    if (uid != null && docUrls.isNotEmpty) {
      await FirebaseService.instance.updateDriverDocumentUrls(
        driverUid: uid,
        vehiclePhotoUrl: docUrls['vehicle'],
        stnkPhotoUrl: docUrls['stnk'],
        simPhotoUrl: docUrls['sim'],
      );
    }

    await FirebaseService.instance.updateDriverProfile(
      name: driverProfile.name,
      bio: driverProfile.bio,
      phone: driverProfile.phone,
      email: driverProfile.email,
      address: driverProfile.address,
      birthDay: driverProfile.birthDay,
      birthMonth: driverProfile.birthMonth,
      birthYear: driverProfile.birthYear,
      vehicleCategory: driverProfile.vehicleCategory,
      vehicleBrand: driverProfile.vehicleBrand,
      plateNumber: driverProfile.plateNumber,
      stnkNumber: driverProfile.stnkNumber,
      simNumber: driverProfile.simNumber,
      vehiclePhotoName: driverProfile.vehiclePhotoName,
      stnkPhotoName: driverProfile.stnkPhotoName,
      simPhotoName: driverProfile.simPhotoName,
      photoBase64: _profilePhotoBase64,
      removePhoto: _removeProfilePhoto,
    );

    await ApiService.instance.syncDriver(
      name: driverProfile.name,
      email: driverProfile.email,
      phone: driverProfile.phone,
      address: driverProfile.address,
      birthDate: _driverBirthDate(
        driverProfile.birthDay,
        driverProfile.birthMonth,
        driverProfile.birthYear,
      ),
      vehicleCategory: driverProfile.vehicleCategory,
      vehicleBrand: driverProfile.vehicleBrand,
      plateNumber: driverProfile.plateNumber,
      stnkNumber: driverProfile.stnkNumber,
      simNumber: driverProfile.simNumber,
      vehiclePhotoUrl: docUrls['vehicle'],
      stnkPhotoUrl: docUrls['stnk'],
      simPhotoUrl: docUrls['sim'],
      lookupEmail: _originalEmail,
    );

    if (!mounted) return;
    toast(context, 'Profil dan dokumen driver disimpan');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Column(children: [
          const Header('Edit Profil Driver'),
          Expanded(
            child: Form(
              key: _k,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                Center(
                  child: Column(children: [
                    GestureDetector(
                      onTap: _showProfilePhotoModal,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Avatar(
                            _nameCtrl.text.isEmpty ? driverProfile.name : _nameCtrl.text,
                            r: 46,
                            image: _editingAvatarImage(),
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: navy,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt_rounded, size: 15, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _showProfilePhotoModal,
                      child: const Text('Ubah foto profil'),
                    ),
                  ]),
                ),
                Box(
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const _SectionTitle(Icons.person_outline_rounded, 'Data Diri', 'Identitas pribadi dan alamat'),
                    Field(
                      'Nama Driver',
                      'Masukkan nama lengkap',
                      ctrl: _nameCtrl,
                      caps: TextCapitalization.words,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                    ),
                    Field('Bio', 'Tulis bio Anda di sini...', ctrl: _bioCtrl, lines: 3),
                    Field(
                      'Nomor Telepon',
                      '08xxxxxxxxxx',
                      ctrl: _phoneCtrl,
                      type: TextInputType.phone,
                      validator: (v) => RegExp(r'^08\d{8,12}$').hasMatch((v ?? '').trim()) ? null : 'Nomor HP tidak valid',
                    ),
                    Field(
                      'Email',
                      'email@example.com',
                      ctrl: _emailCtrl,
                      type: TextInputType.emailAddress,
                      validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Email tidak valid',
                    ),
                    _BirthDatePicker(
                      day: _birthDay,
                      month: _birthMonth,
                      year: _birthYear,
                      onDayChanged: (v) => setState(() => _birthDay = v ?? _birthDay),
                      onMonthChanged: (v) => setState(() => _birthMonth = v ?? _birthMonth),
                      onYearChanged: (v) => setState(() => _birthYear = v ?? _birthYear),
                      errorText: _birthError,
                    ),
                    Field(
                      'Alamat Tempat Tinggal',
                      'Masukkan alamat tempat tinggal',
                      ctrl: _addressCtrl,
                      lines: 3,
                      validator: (v) => (v == null || v.trim().length < 6) ? 'Alamat wajib diisi' : null,
                    ),
                  ]),
                  pad: const EdgeInsets.all(16),
                ),
                const SizedBox(height: 14),
                Box(
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const _SectionTitle(Icons.two_wheeler_rounded, 'Kendaraan & Dokumen', 'Perbarui plat, STNK, SIM & foto'),
                    _VehicleTypeSelector(
                      selected: _vehicleCategory,
                      onSelected: (v) => setState(() => _vehicleCategory = v),
                    ),
                    Field(
                      _vehicleCategory == 'Motor' ? 'Merek & Tipe Motor (Honda / Lainnya)' : 'Merek & Tipe Mobil',
                      'Contoh: Honda Vario 150',
                      ctrl: _brandCtrl,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                    ),
                    Field(
                      'Plat Kendaraan',
                      'Contoh: BL 4567 KY',
                      ctrl: _plateCtrl,
                      caps: TextCapitalization.characters,
                      validator: (v) => (v == null || v.trim().length < 4) ? 'Wajib diisi' : null,
                    ),
                    _DocumentUploadTile(
                      label: 'Foto Kendaraan',
                      hint: 'Unggah foto kendaraan',
                      icon: _vehicleCategory == 'Motor' ? Icons.two_wheeler_rounded : Icons.directions_car_rounded,
                      fileName: _vehiclePhotoName,
                      previewBytes: _vehiclePhotoBytes,
                      onPicked: (doc) => setState(() {
                        _vehiclePhotoName = doc.name;
                        _vehiclePhotoBytes = doc.bytes;
                      }),
                    ),
                    Field(
                      'Nomor STNK',
                      'Nomor registrasi STNK',
                      ctrl: _stnkCtrl,
                      caps: TextCapitalization.characters,
                      validator: (v) => (v == null || v.trim().length < 5) ? 'Wajib diisi' : null,
                    ),
                    _DocumentUploadTile(
                      label: 'Foto STNK',
                      hint: 'Unggah foto STNK',
                      icon: Icons.description_outlined,
                      fileName: _stnkPhotoName,
                      previewBytes: _stnkPhotoBytes,
                      onPicked: (doc) => setState(() {
                        _stnkPhotoName = doc.name;
                        _stnkPhotoBytes = doc.bytes;
                      }),
                    ),
                    Field(
                      _vehicleCategory == 'Motor' ? 'Nomor SIM C' : 'Nomor SIM A',
                      'Nomor SIM',
                      ctrl: _simCtrl,
                      validator: (v) => (v == null || v.trim().length < 6) ? 'Wajib diisi' : null,
                    ),
                    _DocumentUploadTile(
                      label: _vehicleCategory == 'Motor' ? 'Foto SIM C' : 'Foto SIM A',
                      hint: 'Unggah foto SIM',
                      icon: Icons.credit_card_rounded,
                      fileName: _simPhotoName,
                      previewBytes: _simPhotoBytes,
                      onPicked: (doc) => setState(() {
                        _simPhotoName = doc.name;
                        _simPhotoBytes = doc.bytes;
                      }),
                    ),
                  ]),
                  pad: const EdgeInsets.all(16),
                ),
                const SizedBox(height: 16),
                Btn('Simpan Perubahan', _save),
                const SizedBox(height: 20),
              ]),
            ),
          ),
        ]),
      );
}

class _DriverProfileLiveRating extends StatelessWidget {
  final VoidCallback onTap;
  const _DriverProfileLiveRating({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fb = FirebaseService.instance;
    final uid = fb.currentUid;
    if (!fb.isInitialized || fb.firestore == null || uid == null || uid.isEmpty) {
      return InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.star_rounded, color: Color(0xFFF5C518), size: 20),
            SizedBox(width: 4),
            Text('Baru (belum ada ulasan)', style: TextStyle(color: grey)),
          ]),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: fb.firestore!
          .collection('ratings')
          .where('driverUid', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? const [];
        var total = 0.0;
        for (final doc in docs) {
          final r = doc.data()['rating'];
          if (r is num) total += r.toDouble();
        }
        final label = docs.isEmpty
            ? 'Baru (belum ada ulasan)'
            : '${(total / docs.length).toStringAsFixed(1)} (${docs.length} ulasan)';
        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.star_rounded, color: Color(0xFFF5C518), size: 20),
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(color: deep, fontWeight: FontWeight.w600)),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right_rounded, size: 16, color: grey),
            ]),
          ),
        );
      },
    );
  }
}

void _showDriverReviewsSheet(BuildContext context) {
  final fb = FirebaseService.instance;
  final uid = fb.currentUid;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (_, scrollCtrl) {
        if (!fb.isInitialized || fb.firestore == null || uid == null || uid.isEmpty) {
          return const Center(child: Text('Belum terhubung ke Firebase.'));
        }
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Icon(Icons.star_rounded, color: Color(0xFFF5C518), size: 24),
                  SizedBox(width: 8),
                  Text(
                    'Rating & Ulasan Penumpang',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: deep),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: fb.firestore!
                    .collection('ratings')
                    .where('driverUid', isEqualTo: uid)
                    .snapshots(),
                builder: (_, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = (snap.data?.docs ?? const []).toList()
                    ..sort((a, b) {
                      final ta = a.data()['createdAt'];
                      final tb = b.data()['createdAt'];
                      final da = ta is Timestamp ? ta.millisecondsSinceEpoch : 0;
                      final db = tb is Timestamp ? tb.millisecondsSinceEpoch : 0;
                      return db.compareTo(da);
                    });
                  if (docs.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Belum ada ulasan dari penumpang.',
                          style: TextStyle(color: grey),
                        ),
                      ),
                    );
                  }
                  var sum = 0.0;
                  for (final doc in docs) {
                    final r = doc.data()['rating'];
                    if (r is num) sum += r.toDouble();
                  }
                  final avg = (sum / docs.length).toStringAsFixed(1);
                  return ListView.builder(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    itemCount: docs.length + 1,
                    itemBuilder: (_, i) {
                      if (i == 0) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF8E1),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Text(
                                avg,
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  color: deep,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: List.generate(
                                        5,
                                        (s) => Icon(
                                          s < (sum / docs.length).round()
                                              ? Icons.star_rounded
                                              : Icons.star_outline_rounded,
                                          size: 18,
                                          color: const Color(0xFFF5C518),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Dari ${docs.length} ulasan penumpang',
                                      style: const TextStyle(fontSize: 12, color: grey),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      final d = docs[i - 1].data();
                      final stars = (d['rating'] is num) ? (d['rating'] as num).toInt() : 5;
                      final passenger = (d['passengerName'] ?? 'Penumpang').toString();
                      final comment = (d['comment'] ?? '').toString().trim();
                      final orderId = (d['orderId'] ?? '').toString().trim();
                      final ts = d['createdAt'];
                      final dateStr = ts is Timestamp
                          ? '${ts.toDate().day.toString().padLeft(2, '0')}/${ts.toDate().month.toString().padLeft(2, '0')}/${ts.toDate().year}'
                          : '';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    passenger,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: deep,
                                    ),
                                  ),
                                ),
                                if (dateStr.isNotEmpty)
                                  Text(
                                    dateStr,
                                    style: const TextStyle(fontSize: 11, color: grey),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                ...List.generate(
                                  5,
                                  (s) => Icon(
                                    s < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                                    size: 16,
                                    color: const Color(0xFFF5C518),
                                  ),
                                ),
                                if (orderId.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      '#$orderId',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11, color: grey),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (comment.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                comment,
                                style: const TextStyle(fontSize: 13, color: deep),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    ),
  );
}
