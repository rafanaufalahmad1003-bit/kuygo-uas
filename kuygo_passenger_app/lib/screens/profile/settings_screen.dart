import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/services/app_settings_controller.dart';
import '../../core/services/firebase_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/curved_navy_header.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _csPhone = '081263038827';
  static const String _csPhoneDisplay = '+62 812-6303-8827';
  static const String _csEmail = 'trijakakurniawan1@gmail.com';

  bool _pushNotifications = true;
  bool _promoNotifications = true;

  AppSettingsController get _settings => AppSettingsController.instance;
  bool get _en => _settings.isEnglish;

  void _copyToClipboard(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _en ? '$label copied: $value' : '$label disalin: $value',
        ),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final userEmail = FirebaseService.instance.currentUser?.email ?? '';
    final emailCtrl = TextEditingController(text: userEmail);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _en ? 'Reset Password' : 'Ganti Kata Sandi',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _en
                  ? 'We will send a password reset link via Firebase Auth to your email.'
                  : 'Kami akan mengirimkan link reset kata sandi melalui Firebase Auth ke email Anda.',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_en ? 'Cancel' : 'Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = emailCtrl.text.trim();
              Navigator.pop(ctx);
              if (email.isEmpty || !email.contains('@')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _en ? 'Enter a valid email.' : 'Masukkan email yang valid.',
                    ),
                  ),
                );
                return;
              }
              final res = await FirebaseService.instance.sendPasswordReset(email);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    res.success
                        ? (_en
                            ? 'Reset link sent to $email'
                            : 'Link reset kata sandi dikirim ke $email')
                        : (res.errorMessage ?? 'Gagal mengirim email reset'),
                  ),
                  backgroundColor: res.success ? AppColors.success : AppColors.error,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryDark,
            ),
            child: Text(
              _en ? 'Send Link' : 'Kirim Link',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showSavedAddressesDialog() {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _en ? 'Saved Addresses' : 'Alamat Tersimpan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 14),
            _buildAddressTile(
              icon: Icons.school_rounded,
              title: 'Kampus Bukit Indah UNIMAL',
              subtitle: 'Jl. Medan - Banda Aceh, Blang Pulo',
            ),
            const Divider(height: 16),
            _buildAddressTile(
              icon: Icons.school_outlined,
              title: 'Kampus Utama Reuleuet UNIMAL',
              subtitle: 'Jl. Cot Tengku Nie, Reuleuet, Muara Batu',
            ),
            const Divider(height: 16),
            _buildAddressTile(
              icon: Icons.home_rounded,
              title: _en ? 'Student Boarding House' : 'Kos Mahasiswa',
              subtitle: 'Pintu Gerbang Barat UNIMAL, Muara Satu',
            ),
            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildAddressTile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.accentBlue.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.accentBlue, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showHelpCenterDialog() {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _en ? 'Help Center & Customer Service' : 'Pusat Bantuan & Layanan CS',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _en
                  ? 'KuyGo support team is ready to help with rides, payments, and accounts.'
                  : 'Tim layanan pelanggan KuyGo siap membantu masalah perjalanan, pembayaran, dan akun Anda.',
              style: TextStyle(
                fontSize: 13,
                color: cs.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 18),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.phone_in_talk_rounded, color: Color(0xFF16A34A)),
              ),
              title: Text(
                _en ? 'WhatsApp / Phone CS' : 'WhatsApp / Telepon CS',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(_csPhoneDisplay),
              trailing: TextButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _copyToClipboard(_csPhone, _en ? 'Phone number' : 'Nomor CS');
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(_en ? 'Copy' : 'Salin'),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _copyToClipboard(_csPhone, _en ? 'Phone number' : 'Nomor CS');
              },
            ),
            const Divider(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.accentBlue.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.email_rounded, color: AppColors.accentBlue),
              ),
              title: Text(
                _en ? 'Support Email' : 'Email Dukungan',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(_csEmail),
              trailing: TextButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _copyToClipboard(_csEmail, 'Email CS');
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(_en ? 'Copy' : 'Salin'),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _copyToClipboard(_csEmail, 'Email CS');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showFaqSheet() {
    final cs = Theme.of(context).colorScheme;
    final items = _en
        ? const [
            ('How do I book a ride?', 'Select pickup & destination on the Home map, pick Motor or Car, then tap Book.'),
            ('Which payment methods are supported?', 'QRIS, GoPay, DANA, Bank Transfer via Midtrans, and Cash.'),
            ('How do I change my profile photo?', 'Open Profile → Edit Profile → tap the avatar to choose from Gallery or Camera.'),
            ('How do I contact support?', 'Open Help Center CS and reach us at 081263038827 or trijakakurniawan1@gmail.com.'),
          ]
        : const [
            ('Bagaimana cara memesan perjalanan?', 'Pilih titik jemput & tujuan di peta Beranda, pilih Motor atau Mobil, lalu tekan Pesan.'),
            ('Metode pembayaran apa saja yang didukung?', 'QRIS, GoPay, DANA, Transfer Bank melalui Midtrans, serta Tunai.'),
            ('Bagaimana cara mengganti foto profil?', 'Buka Profil → Edit Profil → ketuk foto untuk memilih dari Galeri atau Kamera.'),
            ('Bagaimana cara menghubungi CS?', 'Buka Pusat Bantuan CS di nomor 081263038827 atau email trijakakurniawan1@gmail.com.'),
          ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _en ? 'Frequently Asked Questions' : 'Tanya Jawab (FAQ)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: cs.onSurface),
            ),
            const SizedBox(height: 12),
            ...items.map(
              (item) => ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  item.$1,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      item.$2,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: cs.onSurface.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openTermsPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _LegalInfoPage(
          title: _en ? 'Terms & Conditions' : 'Syarat & Ketentuan',
          subtitle: _en ? 'Effective Date: December 2026' : 'Berlaku sejak: Desember 2026',
          sections: _en
              ? const [
                  ('1. Use of Service', 'KuyGo is a ride-hailing platform connecting passengers and drivers around Universitas Malikussaleh and Lhokseumawe. Users must provide accurate account information.'),
                  ('2. Account & Security', 'Each user is responsible for keeping their Firebase account credentials confidential. Passenger and Driver accounts use separate apps according to their role.'),
                  ('3. Orders & Pricing', 'Fares are calculated dynamically based on route distance using OpenStreetMap / OSRM and displayed before order confirmation.'),
                  ('4. Payments', 'Payments may be completed using Cash, QRIS, GoPay, DANA, or Bank Transfer via Midtrans. Paid transactions are recorded in the system.'),
                  ('5. Contact Us', 'For questions regarding these terms, contact CS at 081263038827 or trijakakurniawan1@gmail.com.'),
                ]
              : const [
                  ('1. Penggunaan Layanan', 'KuyGo adalah platform transportasi online yang menghubungkan penumpang dan driver di area Universitas Malikussaleh, Lhokseumawe, dan sekitarnya. Pengguna wajib mengisi data akun yang benar.'),
                  ('2. Akun & Keamanan', 'Setiap pengguna bertanggung jawab menjaga kerahasiaan akun Firebase miliknya. Akun Passenger dan Driver terpisah sesuai peran masing-masing aplikasi.'),
                  ('3. Pemesanan & Tarif', 'Tarif perjalanan dihitung secara dinamis berdasarkan jarak rute jalan asli (OSRM / OpenStreetMap) dan ditampilkan secara transparan sebelum pemesanan dikonfirmasi.'),
                  ('4. Pembayaran', 'Pembayaran dapat dilakukan melalui Tunai, QRIS, GoPay, DANA, maupun Transfer Bank via Midtrans. Transaksi yang berhasil akan dicatat di riwayat perjalanan.'),
                  ('5. Pembatalan & Etika', 'Pengguna diharapkan menjaga sopan santun selama perjalanan dan chat. Pembatalan dapat dilakukan selama perjalanan belum dimulai.'),
                  ('6. Hubungi Kami', 'Pertanyaan terkait syarat dan ketentuan ini dapat disampaikan melalui CS di 081263038827 atau email trijakakurniawan1@gmail.com.'),
                ],
        ),
      ),
    );
  }

  void _openPrivacyPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _LegalInfoPage(
          title: _en ? 'Privacy Policy' : 'Kebijakan Privasi',
          subtitle: _en ? 'Last Updated: December 2026' : 'Diperbarui: Desember 2026',
          sections: _en
              ? const [
                  ('1. Data We Collect', 'KuyGo collects name, email, phone number, profile photo (when uploaded), GPS location for pickup/drop-off, order history, and chat messages.'),
                  ('2. How We Use Data', 'Data is used solely to match passengers with drivers, calculate accurate routes & fares, process payments, send notifications, and improve safety.'),
                  ('3. Data Storage & Security', 'Account data, chats, orders, and ratings are stored securely in Google Firebase (Auth & Cloud Firestore) and the KuyGo MySQL backend.'),
                  ('4. Location & Gallery Permissions', 'Location permission is required for pickup points and live tracking. Gallery/Camera permissions are used only when you choose a profile photo.'),
                  ('5. Privacy Inquiries', 'You may request data updates or deletion by contacting 081263038827 or trijakakurniawan1@gmail.com.'),
                ]
              : const [
                  ('1. Data yang Kami Kumpulkan', 'KuyGo mengumpulkan nama, email, nomor telepon, foto profil (jika diunggah), koordinat lokasi GPS untuk penjemputan/tujuan, riwayat pesanan, dan pesan chat.'),
                  ('2. Penggunaan Data', 'Data digunakan untuk menghubungkan penumpang dengan driver, menghitung rute & tarif akurat, memproses pembayaran, mengirim notifikasi perjalanan, serta meningkatkan keamanan layanan.'),
                  ('3. Penyimpanan & Keamanan', 'Data akun, chat real-time, order, dan rating disimpan menggunakan infrastruktur Google Firebase (Auth & Cloud Firestore) serta database MySQL backend KuyGo.'),
                  ('4. Izin Lokasi & Galeri/Kamera', 'Izin lokasi diperlukan untuk menentukan titik jemput dan pelacakan rute. Izin kamera/galeri hanya diakses saat Anda memilih atau mengganti foto profil.'),
                  ('5. Hak Pengguna', 'Anda dapat mengubah data profil kapan saja melalui menu Edit Profil, atau mengajukan penghapusan akun melalui CS di 081263038827 / email trijakakurniawan1@gmail.com.'),
                ],
        ),
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.error),
            const SizedBox(width: 8),
            Text(
              _en ? 'Delete Account' : 'Hapus Akun',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Text(
          _en
              ? 'To delete your account permanently, please contact CS at 081263038827 or trijakakurniawan1@gmail.com.'
              : 'Untuk penghapusan akun secara permanen, silakan hubungi CS di 081263038827 atau email trijakakurniawan1@gmail.com.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_en ? 'Close' : 'Tutup'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _copyToClipboard(_csEmail, 'Email CS');
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(
              _en ? 'Copy CS Email' : 'Salin Email CS',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final muted = cs.onSurface.withValues(alpha: 0.65);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CurvedNavyHeader(
              title: _en ? 'Settings & Help' : 'Pengaturan & Bantuan',
              showBackButton: true,
              bottomPadding: 24,
            ),

            const SizedBox(height: 16),

            // ── Section 1: Akun & Keamanan ──
            _buildSectionHeader(_en ? 'Account & Security' : 'Akun & Keamanan'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: _cardDecoration(context),
                child: Column(
                  children: [
                    _buildTile(
                      icon: Icons.lock_outline_rounded,
                      title: _en ? 'Change Password' : 'Ganti Kata Sandi',
                      subtitle: _en
                          ? 'Send reset link via Firebase Auth'
                          : 'Kirim link reset lewat Firebase Auth',
                      onTap: _showChangePasswordDialog,
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildTile(
                      icon: Icons.shield_outlined,
                      title: _en ? 'Account Security' : 'Keamanan Akun',
                      subtitle: _en
                          ? 'Protected by Firebase Authentication'
                          : 'Dilindungi Firebase Authentication',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _en ? 'Safe' : 'Aman',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _en
                                  ? 'Your account is verified and secured.'
                                  : 'Akun Anda terhubung dan aman dengan Firebase.',
                            ),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildTile(
                      icon: Icons.bookmark_border_rounded,
                      title: _en ? 'Saved Addresses' : 'Alamat Tersimpan',
                      subtitle: 'Kampus UNIMAL, Kos, Rumah',
                      onTap: _showSavedAddressesDialog,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ── Section 2: Preferensi & Notifikasi ──
            _buildSectionHeader(_en ? 'Preferences & Notifications' : 'Preferensi & Notifikasi'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: _cardDecoration(context),
                child: Column(
                  children: [
                    SwitchListTile(
                      value: _pushNotifications,
                      onChanged: (val) => setState(() => _pushNotifications = val),
                      secondary: Icon(
                        Icons.notifications_active_outlined,
                        color: isDark ? const Color(0xFF60A5FA) : AppColors.primaryDark,
                      ),
                      title: Text(
                        _en ? 'Ride Notifications' : 'Notifikasi Perjalanan',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        _en ? 'Order & driver status updates' : 'Status pesanan dan driver',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.accentBlue,
                    ),
                    const Divider(height: 1, indent: 56),
                    SwitchListTile(
                      value: _promoNotifications,
                      onChanged: (val) => setState(() => _promoNotifications = val),
                      secondary: Icon(
                        Icons.local_offer_outlined,
                        color: isDark ? const Color(0xFF60A5FA) : AppColors.primaryDark,
                      ),
                      title: Text(
                        _en ? 'Promo & Discounts' : 'Info Promo & Diskon',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        _en ? 'Vouchers & cashback alerts' : 'Voucher hemat & cashback',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.accentBlue,
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: Icon(
                        Icons.language_rounded,
                        color: isDark ? const Color(0xFF60A5FA) : AppColors.primaryDark,
                      ),
                      title: Text(
                        _en ? 'Language' : 'Bahasa',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        _settings.languageLabel,
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: muted),
                      onTap: () {
                        setState(() => _settings.toggleLanguage());
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _en
                                  ? 'Language changed to English'
                                  : 'Bahasa diubah ke Bahasa Indonesia',
                            ),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    SwitchListTile(
                      value: _settings.isDarkMode,
                      onChanged: (val) {
                        setState(() => _settings.setDarkMode(val));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              val
                                  ? (_en ? 'Dark mode enabled' : 'Mode Gelap diaktifkan')
                                  : (_en ? 'Light mode enabled' : 'Mode Terang diaktifkan'),
                            ),
                          ),
                        );
                      },
                      secondary: Icon(
                        Icons.dark_mode_outlined,
                        color: isDark ? const Color(0xFF60A5FA) : AppColors.primaryDark,
                      ),
                      title: Text(
                        _en ? 'Dark Mode' : 'Mode Tampilan Gelap',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        _en
                            ? 'Comfortable look at night'
                            : 'Tampilan nyaman di malam hari',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.accentBlue,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ── Section 3: Bantuan & Info Hukum ──
            _buildSectionHeader(_en ? 'Help & Information' : 'Bantuan & Informasi'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: _cardDecoration(context),
                child: Column(
                  children: [
                    _buildTile(
                      icon: Icons.support_agent_rounded,
                      title: _en ? 'Help Center CS' : 'Pusat Bantuan CS',
                      subtitle: '$_csPhoneDisplay • $_csEmail',
                      onTap: _showHelpCenterDialog,
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildTile(
                      icon: Icons.quiz_outlined,
                      title: _en ? 'FAQ' : 'Tanya Jawab (FAQ)',
                      subtitle: _en ? 'App usage guide' : 'Panduan penggunaan aplikasi',
                      onTap: _showFaqSheet,
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildTile(
                      icon: Icons.description_outlined,
                      title: _en ? 'Terms & Conditions' : 'Syarat & Ketentuan',
                      onTap: _openTermsPage,
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildTile(
                      icon: Icons.privacy_tip_outlined,
                      title: _en ? 'Privacy Policy' : 'Kebijakan Privasi',
                      onTap: _openPrivacyPage,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // App Version Footer
            Center(
              child: Column(
                children: [
                  Text(
                    'KuyGo Passenger v1.0.0',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Universitas Malikussaleh • Lhokseumawe, Aceh',
                    style: TextStyle(
                      fontSize: 11,
                      color: muted.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: _showDeleteAccountDialog,
                    child: Text(
                      _en ? 'Delete Account' : 'Hapus Akun',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: isDark ? const Color(0xFF93C5FD) : AppColors.primaryDark,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark ? const Color(0xFF132032) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: isDark ? const Color(0xFF23354D) : AppColors.grey200,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(
        icon,
        color: isDark ? const Color(0xFF60A5FA) : AppColors.primaryDark,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: cs.onSurface,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: cs.onSurface.withValues(alpha: 0.65),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : null,
      trailing: trailing ??
          Icon(
            Icons.chevron_right_rounded,
            color: cs.onSurface.withValues(alpha: 0.45),
          ),
      onTap: onTap,
    );
  }
}

class _LegalInfoPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<(String, String)> sections;

  const _LegalInfoPage({
    required this.title,
    required this.subtitle,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          CurvedNavyHeader(
            title: title,
            showBackButton: true,
            bottomPadding: 20,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 14),
                ...sections.map(
                  (s) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF132032) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? const Color(0xFF23354D) : AppColors.grey200,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.$1,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isDark ? const Color(0xFF93C5FD) : AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.$2,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.55,
                            color: cs.onSurface.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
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
