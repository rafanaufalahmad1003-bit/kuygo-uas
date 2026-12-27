import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/firebase_service.dart';
import '../../core/widgets/curved_navy_header.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _name = 'Pengguna KuyGo';
  String _subtitle = '';
  Uint8List? _photoBytes;
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseService.instance.currentUser;
    var name = (user?.displayName ?? '').trim();
    var subtitle = (user?.phoneNumber ?? user?.email ?? '').trim();
    Uint8List? photoBytes;
    String? photoUrl = user?.photoURL;

    final data = await FirebaseService.instance.getPassengerProfile();
    if (data != null) {
      if ((data['name'] ?? '').toString().trim().isNotEmpty) {
        name = data['name'].toString().trim();
      }
      final phone = (data['phone'] ?? '').toString().trim();
      final email = (data['email'] ?? '').toString().trim();
      if (phone.isNotEmpty) {
        subtitle = phone;
      } else if (email.isNotEmpty) {
        subtitle = email;
      }
      final b64 = data['photoBase64']?.toString();
      if (b64 != null && b64.isNotEmpty) {
        try {
          photoBytes = base64Decode(b64);
        } catch (_) {}
      }
      if ((data['photoUrl'] ?? '').toString().isNotEmpty) {
        photoUrl = data['photoUrl'].toString();
      }
    }

    if (!mounted) return;
    setState(() {
      if (name.isNotEmpty) _name = name;
      _subtitle = subtitle.isNotEmpty ? subtitle : 'Belum ada nomor telepon';
      _photoBytes = photoBytes;
      _photoUrl = photoUrl;
    });
  }

  ImageProvider? _avatarImage() {
    if (_photoBytes != null) return MemoryImage(_photoBytes!);
    if (_photoUrl != null && _photoUrl!.isNotEmpty) {
      return NetworkImage(_photoUrl!);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final avatarImg = _avatarImage();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Curved Navy Header (matching Figma Frame 2) ──
            CurvedNavyHeader(
              title: 'Profil',
              showBackButton: true,
              bottomPadding: 28,
              child: Center(
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    // Large center avatar
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primaryBlue,
                        border: Border.all(color: AppColors.white, width: 2.5),
                        image: avatarImg != null
                            ? DecorationImage(image: avatarImg, fit: BoxFit.cover)
                            : null,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: avatarImg == null
                          ? const Center(
                              child: Icon(Icons.person, color: AppColors.white, size: 48),
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ── 4 Menu Items Card (matching Figma Frame 2) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.grey200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildFigmaMenuItem(
                      icon: Icons.edit_outlined,
                      title: 'Edit Profil',
                      onTap: () async {
                        await Navigator.pushNamed(context, AppConstants.editProfileRoute);
                        if (mounted) _loadProfile();
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildFigmaMenuItem(
                      icon: Icons.history_rounded,
                      title: 'Riwayat Perjalanan',
                      onTap: () {
                        Navigator.pushNamed(context, AppConstants.tripHistoryRoute);
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildFigmaMenuItem(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Metode Pembayaran',
                      onTap: () {
                        Navigator.pushNamed(context, AppConstants.paymentMethodsRoute);
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _buildFigmaMenuItem(
                      icon: Icons.settings_outlined,
                      title: 'Pengaturan & Bantuan',
                      onTap: () {
                        Navigator.pushNamed(context, AppConstants.settingsRoute);
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Logout Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextButton.icon(
                onPressed: () async {
                  await FirebaseService.instance.signOut();
                  if (!context.mounted) return;
                  Navigator.pushNamedAndRemoveUntil(context, AppConstants.welcomeRoute, (route) => false);
                },
                icon: const Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
                label: const Text(
                  'Keluar dari Akun',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),

      // ── Bottom Navigation Bar (4 items, Profil active) ──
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
          currentIndex: 3,
          onTap: (index) {
            if (index == 0) {
              Navigator.pushReplacementNamed(context, AppConstants.homeRoute);
            } else if (index == 1) {
              Navigator.pushReplacementNamed(context, AppConstants.chatHistoryRoute);
            } else if (index == 2) {
              Navigator.pushReplacementNamed(context, AppConstants.tripHistoryRoute);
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

  Widget _buildFigmaMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryDark, size: 22),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.grey400, size: 20),
          ],
        ),
      ),
    );
  }
}
