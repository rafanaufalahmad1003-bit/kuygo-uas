import 'dart:async';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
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
  });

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
  const Avatar(this.name, {super.key, this.r = 26});
  @override
  Widget build(BuildContext c) => CircleAvatar(
      radius: r,
      backgroundColor: const Color(0xFFC5D5E8),
      child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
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
        Avatar(kOrder.passenger),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(kOrder.passenger, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: deep)),
          Text(kOrder.phone, style: const TextStyle(fontSize: 13, color: grey)),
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

// Peta asli (OpenStreetMap via flutter_map). Koordinat masih perkiraan, sesuaikan.
const _pickup = LatLng(5.2260, 97.0440);
const _dest = LatLng(5.2310, 97.0520);

class MapMock extends StatelessWidget {
  const MapMock({super.key});
  Marker _pin(LatLng p, Color col) => Marker(
      point: p,
      width: 44,
      height: 44,
      alignment: Alignment.topCenter,
      child: Icon(Icons.location_on, color: col, size: 44));
  @override
  Widget build(BuildContext c) => FlutterMap(
        options: MapOptions(
            initialCenter: LatLng((_pickup.latitude + _dest.latitude) / 2, (_pickup.longitude + _dest.longitude) / 2),
            initialZoom: 15),
        children: [
          TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.kuygo_driver'),
          PolylineLayer(polylines: [Polyline(points: [_pickup, _dest], strokeWidth: 5, color: accent)]),
          MarkerLayer(markers: [_pin(_pickup, navy), _pin(_dest, red)]),
        ],
      );
}

// ───────── Splash ─────────
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () {
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
    });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: Colors.white,
        body: Stack(children: [
          const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.navigation_rounded, size: 90, color: accent),
            SizedBox(height: 16),
            Brand(),
          ])),
          Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: 300,
                decoration: const BoxDecoration(
                    color: navy, borderRadius: BorderRadius.vertical(top: Radius.elliptical(500, 90))),
                child: const Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                        padding: EdgeInsets.only(top: 70),
                        child: Icon(Icons.location_city, size: 120, color: Color(0xFF7FB1E8)))),
              )),
        ]),
      );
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

  Future<void> _handleLogin() async {
    if (!_k.currentState!.validate() || _loading || _googleLoading) return;
    setState(() => _loading = true);
    final res = await FirebaseService.instance.signInWithEmail(
      email: _id.text.trim(),
      password: _pw.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (res.success) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const Shell()),
        (r) => false,
      );
    } else {
      toast(context, res.errorMessage ?? 'Login driver gagal');
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_loading || _googleLoading) return;
    setState(() => _googleLoading = true);
    final res = await FirebaseService.instance.signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);

    if (res.success) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const Shell()),
        (r) => false,
      );
    } else {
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
                    Field('Nomor HP / Email', 'Masukkan nomor HP atau email', ctrl: _id, validator: _req),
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

  Future<void> _set(bool v) async {
    if (v == online && !_checkingLocation) return;
    if (!v) {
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
            child: ListView(padding: const EdgeInsets.all(16), children: [
          Box(Column(children: [
            Row(children: [
              CircleAvatar(radius: 30, backgroundColor: navy, child: const Icon(Icons.person, color: Colors.white, size: 34)),
              const SizedBox(width: 16),
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('KuyGo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: navy)),
                Text('Siap antar, kapan saja!', style: TextStyle(color: accent, fontWeight: FontWeight.w500)),
              ]),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(border: Border.all(color: line), borderRadius: BorderRadius.circular(16)),
              child: const Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                Stat('Order hari ini', '19'),
                SizedBox(height: 40, child: VerticalDivider()),
                Stat('Pendapatan hari ini', 'Rp 191.000'),
              ]),
            ),
            const SizedBox(height: 16),
            Row(children: [
              _mode('Online', 'Terima order', online, Icons.person_add_alt_1, () => _set(true)),
              const SizedBox(width: 14),
              _mode('Offline', 'Tidak terima order', !online, Icons.person_off, () => _set(false)),
            ]),
            const SizedBox(height: 20),
            if (!online)
              const Icon(Icons.weekend_rounded, size: 130, color: Color(0xFF3A6FC4))
            else ...[
              const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Menu cepat', style: TextStyle(fontWeight: FontWeight.w700, color: deep, fontSize: 16))),
              const SizedBox(height: 10),
              Row(children: [
                _quick(Icons.history, 'Riwayat\norder', () => widget.onTab(1)),
                const SizedBox(width: 10),
                _quick(Icons.account_balance_wallet, 'Pendapatan', () => go(c, const EarningsPage())),
                const SizedBox(width: 10),
                _quick(Icons.person, 'Profil', () => widget.onTab(3)),
              ]),
            ],
          ])),
        ])),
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
            RouteInfo(kOrder.pickup, kOrder.dest, pickLabel: 'Lokasi: Anda'),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _s('Jarak', '${kOrder.km} km'),
              _s('Tarif', rp(kOrder.fare)),
              _s('Durasi', '${kOrder.minutes} menit'),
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

class StartTripPage extends StatelessWidget {
  const StartTripPage({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        body: Column(children: [
          const Header('Mulai perjalanan'),
          const Expanded(child: MapMock()),
          Sheet([
            const PassengerRow(),
            const SizedBox(height: 14),
            RouteInfo('${kOrder.pickup}\n${kOrder.pickupCity}', kOrder.dest),
            const SizedBox(height: 10),
            Center(
                child: Column(children: [
              Text(TimeOfDay.now().format(c), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: deep)),
              const Text('Waktu penjemputan', style: TextStyle(color: grey)),
            ])),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: Btn('Chat', () => go(c, const ChatListPage(back: true)), outline: true),
              ),
              const SizedBox(width: 12),
              Expanded(child: Btn('Telepon', () => go(c, const CallPage('Taki')), outline: true)),
            ]),
            const SizedBox(height: 12),
            Btn('Mulai perjalanan', () => go(c, const TripPage())),
          ]),
        ]),
      );
}

class TripPage extends StatefulWidget {
  const TripPage({super.key});
  @override
  State<TripPage> createState() => _TripPageState();
}

class _TripPageState extends State<TripPage> {
  int stage = 0;
  static const titles = ['Menuju lokasi jemput', 'Perjalanan sedang berlangsung', 'Tiba di Tujuan'];
  static const btns = ['Penumpang sudah naik', 'Sampai di tujuan', 'Selesai'];

  Widget _dot(int i) => CircleAvatar(radius: 7, backgroundColor: i <= stage ? accent : const Color(0xFF7A8499));
  Widget _ln(int i) => Expanded(child: Container(height: 2, color: i < stage ? accent : line));

  @override
  Widget build(BuildContext c) {
    final subs = ['Menuju ${kOrder.pickup}', 'Menuju ${kOrder.dest}', 'Tiba di ${kOrder.dest}'];
    return Scaffold(
      body: Column(children: [
        const Header('Navigasi order'),
        const Expanded(child: MapMock()),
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
          RouteInfo(kOrder.pickup, kOrder.dest, pickLabel: 'Lokasi jemput'),
          const SizedBox(height: 16),
          Btn(btns[stage], () {
            if (stage < 2) {
              setState(() => stage++);
            } else {
              go(c, const PaymentPage());
            }
          }),
        ]),
      ]),
    );
  }
}

class PaymentPage extends StatelessWidget {
  const PaymentPage({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        body: Column(children: [
          const Header('Pembayaran'),
          Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: [
            Box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Detail Tarif', style: TextStyle(fontWeight: FontWeight.w700, color: deep)),
              Kv('Tarif perjalanan', rp(kOrder.fare)),
              const Kv('Metode', 'GoPay'),
              const Divider(),
              Kv('Total', rp(kOrder.fare), big: true),
            ])),
            const SizedBox(height: 14),
            Box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Metode Pembayaran', style: TextStyle(fontWeight: FontWeight.w700, color: deep)),
              const SizedBox(height: 12),
              Box(
                  const Row(children: [
                    CircleAvatar(backgroundColor: Color(0xFF00AED6), child: Icon(Icons.account_balance_wallet, color: Colors.white)),
                    SizedBox(width: 12),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('GoPay', style: TextStyle(fontWeight: FontWeight.w700)),
                      Text('e-wallet', style: TextStyle(color: grey, fontSize: 12)),
                    ]),
                  ]),
                  color: bg),
              const SizedBox(height: 12),
              Row(children: [
                const CircleAvatar(backgroundColor: Color(0xFFC5D5E8), child: Icon(Icons.person, color: navy)),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Penerima', style: TextStyle(color: grey, fontSize: 12)),
                  Text(driverName, style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ]),
            ])),
            const SizedBox(height: 28),
            Btn('Selesaikan Perjalanan', () => go(c, const SummaryPage())),
          ])),
        ]),
      );
}

Widget _detailGrid() => Box(Column(children: [
      Kv('Jarak tempuh', '${kOrder.km} km'),
      Kv('Durasi', '${kOrder.minutes} menit'),
      Kv('Tarif', rp(kOrder.fare)),
      Kv('Pendapatan', rp(kOrder.fare)),
    ]));

class SummaryPage extends StatelessWidget {
  const SummaryPage({super.key});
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
            const Text('Terima kasih sudah mengantar\npenumpang dengan aman.', textAlign: TextAlign.center, style: TextStyle(color: grey)),
            const SizedBox(height: 20),
            _detailGrid(),
            const SizedBox(height: 20),
            Btn('Kembali ke Beranda', () => home(c)),
            const SizedBox(height: 10),
            Btn('Lihat Rincian Perjalanan', () => go(c, const TripDetailPage()), outline: true),
          ])),
        ]),
      );
}

class TripDetailPage extends StatelessWidget {
  const TripDetailPage({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        body: Column(children: [
          const Header('Rincian perjalanan'),
          Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: [
            const Text('Order #KYG123456', style: TextStyle(fontWeight: FontWeight.w700, color: deep, fontSize: 16)),
            const SizedBox(height: 12),
            Box(RouteInfo('${kOrder.pickup}\n${kOrder.pickupCity}', '${kOrder.dest}\n${kOrder.destAddr}')),
            const SizedBox(height: 12),
            Box(Column(children: [
              Kv('Jarak tempuh', '${kOrder.km} km'),
              Kv('Durasi', '${kOrder.minutes} menit'),
              Kv('Tarif', rp(kOrder.fare)),
              const Kv('Metode Pembayaran', 'GoPay'),
              Kv('Pendapatan', rp(kOrder.fare)),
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
        route: '${kOrder.pickup} ➔ ${kOrder.dest}',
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
  const CallPage(this.name, {super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          Header('Panggilan', sub: name),
          const Spacer(),
          Avatar(name, r: 80),
          const SizedBox(height: 16),
          Text(name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: deep)),
          const SizedBox(height: 12),
          const Text('Memanggil...', style: TextStyle(color: accent)),
          const Spacer(),
          GestureDetector(
              onTap: () => Navigator.pop(c),
              child: const CircleAvatar(radius: 36, backgroundColor: Color(0xFFD93434), child: Icon(Icons.call_end, color: Colors.white, size: 30))),
          const SizedBox(height: 8),
          const Text('Akhiri panggilan', style: TextStyle(color: grey)),
          const SizedBox(height: 60),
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
  @override
  Widget build(BuildContext c) => Scaffold(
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
              child: t >= 2
                  ? Center(child: Text('Maaf, belum ada perjalanan yang ${t == 2 ? 'diproses' : 'dibatalkan'}', style: const TextStyle(color: grey)))
                  : ListView(padding: const EdgeInsets.all(16), children: [
                      for (final o in _orders)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Box(Row(children: [
                              Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${o.$1} → ${o.$2}', style: const TextStyle(fontWeight: FontWeight.w600, color: deep)),
                                const SizedBox(height: 4),
                                Text(o.$4, style: const TextStyle(color: grey, fontSize: 12)),
                              ])),
                              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                Text(rp(o.$3), style: const TextStyle(fontWeight: FontWeight.w700, color: navy)),
                                const Text('Selesai', style: TextStyle(color: Color(0xFF2EB872), fontSize: 12)),
                              ]),
                            ]))),
                    ])),
        ]),
      );
}

class EarningsPage extends StatelessWidget {
  const EarningsPage({super.key});
  @override
  Widget build(BuildContext c) {
    const total = 191000, count = 19;
    return Scaffold(
      body: Column(children: [
        const Header('Pendapatan'),
        Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
          Box(Column(children: [
            const Text('Total Pendapatan', style: TextStyle(color: grey)),
            Text(rp(total), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: navy)),
            const Text('1 - 7 Oktober 2026', style: TextStyle(color: grey, fontSize: 12)),
            const Divider(height: 28),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              const Stat('Order selesai', '$count'),
              Stat('Rata-rata per order', rp((total / count).round())),
            ]),
          ])),
          const SizedBox(height: 16),
          const Text('Riwayat Pendapatan', style: TextStyle(fontWeight: FontWeight.w700, color: deep, fontSize: 16)),
          const SizedBox(height: 8),
          for (final e in const [
            ('07 Oktober', 12000), ('06 Oktober', 22000), ('05 Oktober', 16000), ('04 Oktober', 20000), ('03 Oktober', 15000),
          ])
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Box(Kv(e.$1, rp(e.$2)), pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 6))),
        ])),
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
            Avatar(driverProfile.name, r: 44),
            const SizedBox(height: 10),
            Text(driverProfile.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: deep)),
            const SizedBox(height: 2),
            Text(driverProfile.bio, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: grey)),
            const SizedBox(height: 8),
            const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.star, color: Color(0xFFF5C518), size: 20),
              Text(' 4.8 (120 ulasan)', style: TextStyle(color: grey)),
            ]),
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
      ..simPhotoName = _simPhotoName;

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
                    Avatar(_nameCtrl.text.isEmpty ? driverProfile.name : _nameCtrl.text, r: 44),
                    TextButton(
                      onPressed: () => toast(c, 'Foto profil terhubung ke akun driver'),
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
