import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/curved_navy_header.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushNotifications = true;
  bool _promoNotifications = true;
  bool _darkMode = false;
  String _selectedLanguage = 'Bahasa Indonesia';

  void _showChangePasswordDialog() {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Ganti Kata Sandi', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Kata Sandi Saat Ini',
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Kata Sandi Baru',
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Kata sandi berhasil diperbarui!'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryDark),
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSavedAddressesDialog() {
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
            const Center(
              child: SizedBox(
                width: 40,
                height: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.grey300, borderRadius: BorderRadius.all(Radius.circular(2))),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Alamat Tersimpan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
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
              title: 'Kos Mahasiswa',
              subtitle: 'Pintu Gerbang Barat UNIMAL, Muara Satu',
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Fitur tambah alamat segera hadir')),
                );
              },
              icon: const Icon(Icons.add_location_alt_rounded, color: Colors.white),
              label: const Text('Tambah Alamat Baru', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildAddressTile({required IconData icon, required String title, required String subtitle}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.accentBlue.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.accentBlue, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
        const Icon(Icons.edit_outlined, size: 18, color: AppColors.grey500),
      ],
    );
  }

  void _showHelpCenterDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pusat Bantuan & Layanan CS',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tim layanan pelanggan KuyGo siap membantu 24/7 di area kampus dan sekitarnya.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Color(0xFFE8F5E9), shape: BoxShape.circle),
                child: const Icon(Icons.chat_bubble_rounded, color: Color(0xFF2E7D32)),
              ),
              title: const Text('Live Chat WhatsApp CS', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('+62 822-7788-9900'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Menghubungkan ke WhatsApp Customer Service KuyGo...')),
                );
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Color(0xFFE3F2FD), shape: BoxShape.circle),
                child: const Icon(Icons.email_rounded, color: AppColors.accentBlue),
              ),
              title: const Text('Email Dukungan', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('support@kuygo.unimal.ac.id'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Membuka aplikasi email...')),
                );
              },
            ),
            const SizedBox(height: 12),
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
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error),
            SizedBox(width: 8),
            Text('Hapus Akun', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin menghapus akun KuyGo? Seluruh data riwayat dan saldo KuyPay akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Permintaan penghapusan akun diproses.')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Hapus Akun', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CurvedNavyHeader(
              title: 'Pengaturan & Bantuan',
              showBackButton: true,
              bottomPadding: 24,
            ),

            const SizedBox(height: 16),

            // ── Section 1: Akun & Keamanan ──
            _buildSectionHeader('Akun & Keamanan'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: _cardDecoration(),
                child: Column(
                  children: [
                    _buildTile(
                      icon: Icons.lock_outline_rounded,
                      title: 'Ganti Kata Sandi',
                      subtitle: 'Perbarui kata sandi akun Anda',
                      onTap: _showChangePasswordDialog,
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildTile(
                      icon: Icons.shield_outlined,
                      title: 'Keamanan Akun',
                      subtitle: 'Verifikasi 2 Langkah aktif',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.successLight, borderRadius: BorderRadius.circular(10)),
                        child: const Text('Aman', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
                      ),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Akun Anda sudah terverifikasi dan aman.')),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildTile(
                      icon: Icons.bookmark_border_rounded,
                      title: 'Alamat Tersimpan',
                      subtitle: 'Kampus UNIMAL, Kos, Rumah',
                      onTap: _showSavedAddressesDialog,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ── Section 2: Preferensi & Notifikasi ──
            _buildSectionHeader('Preferensi & Notifikasi'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: _cardDecoration(),
                child: Column(
                  children: [
                    SwitchListTile(
                      value: _pushNotifications,
                      onChanged: (val) => setState(() => _pushNotifications = val),
                      secondary: const Icon(Icons.notifications_active_outlined, color: AppColors.primaryDark),
                      title: const Text('Notifikasi Perjalanan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: const Text('Status pesanan dan driver', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.accentBlue,
                    ),
                    const Divider(height: 1, indent: 56),
                    SwitchListTile(
                      value: _promoNotifications,
                      onChanged: (val) => setState(() => _promoNotifications = val),
                      secondary: const Icon(Icons.local_offer_outlined, color: AppColors.primaryDark),
                      title: const Text('Info Promo & Diskon', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: const Text('Voucher hemat & cashback', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.accentBlue,
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.language_rounded, color: AppColors.primaryDark),
                      title: const Text('Bahasa', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text(_selectedLanguage, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.grey400),
                      onTap: () {
                        setState(() {
                          _selectedLanguage = _selectedLanguage == 'Bahasa Indonesia' ? 'English' : 'Bahasa Indonesia';
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Bahasa diubah ke $_selectedLanguage')),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    SwitchListTile(
                      value: _darkMode,
                      onChanged: (val) {
                        setState(() => _darkMode = val);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(val ? 'Mode Gelap diaktifkan' : 'Mode Terang diaktifkan')),
                        );
                      },
                      secondary: const Icon(Icons.dark_mode_outlined, color: AppColors.primaryDark),
                      title: const Text('Mode Tampilan Gelap', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: const Text('Tampilan nyaman di malam hari', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.accentBlue,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ── Section 3: Bantuan & Info Hukum ──
            _buildSectionHeader('Bantuan & Informasi'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: _cardDecoration(),
                child: Column(
                  children: [
                    _buildTile(
                      icon: Icons.support_agent_rounded,
                      title: 'Pusat Bantuan CS',
                      subtitle: 'Hubungi tim dukungan KuyGo',
                      onTap: _showHelpCenterDialog,
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildTile(
                      icon: Icons.quiz_outlined,
                      title: 'Tanya Jawab (FAQ)',
                      subtitle: 'Panduan penggunaan aplikasi',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('FAQ KuyGo UNIMAL: Pembayaran, Promo, & Rute Kampus.')),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildTile(
                      icon: Icons.description_outlined,
                      title: 'Syarat & Ketentuan',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Ketentuan Layanan KuyGo v1.0.0')),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildTile(
                      icon: Icons.privacy_tip_outlined,
                      title: 'Kebijakan Privasi',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Data Anda aman dan terenkripsi.')),
                        );
                      },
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
                  const Text(
                    'KuyGo Passenger v1.0.0',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.grey500),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Universitas Malikussaleh • Lhokseumawe, Aceh',
                    style: TextStyle(fontSize: 11, color: AppColors.grey400),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: _showDeleteAccountDialog,
                    child: const Text(
                      'Hapus Akun',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.error),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryDark,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.grey200),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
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
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryDark),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)) : null,
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: AppColors.grey400),
      onTap: onTap,
    );
  }
}
