import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/custom_app_bar.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final List<Map<String, dynamic>> _notifications = [
    {
      'title': 'Diskon 50% Menunggumu!',
      'desc': 'Gunakan kode KUYHEMAT untuk diskon hingga Rp 20.000 pada perjalanan KuyRide.',
      'time': '10 menit yang lalu',
      'icon': Icons.local_offer_rounded,
      'color': AppColors.accentBlue,
      'unread': true,
      'category': 'Promo',
    },
    {
      'title': 'Driver Sedang Menuju Lokasimu',
      'desc': 'Driver Budi (BK 1234 AB) sedang dalam perjalanan menjemputmu di Jl. Sudirman.',
      'time': '1 jam yang lalu',
      'icon': Icons.two_wheeler_rounded,
      'color': AppColors.success,
      'unread': true,
      'category': 'Perjalanan',
    },
    {
      'title': 'Perjalanan Berhasil Selesai',
      'desc': 'Terima kasih telah menggunakan KuyGo! Jangan lupa beri ulasan untuk driver.',
      'time': 'Kemarin, 17:30',
      'icon': Icons.check_circle_outline_rounded,
      'color': AppColors.primaryBlue,
      'unread': false,
      'category': 'Perjalanan',
    },
    {
      'title': 'Keamanan Akun Terverifikasi',
      'desc': 'Nomor handphone Anda telah berhasil diverifikasi dengan aman.',
      'time': '2 hari yang lalu',
      'icon': Icons.shield_outlined,
      'color': Colors.orange,
      'unread': false,
      'category': 'Info',
    },
    {
      'title': 'Selamat Datang di KuyGo!',
      'desc': 'Nikmati kemudahan bepergian bersama KuyGo Passenger setiap hari.',
      'time': '3 hari yang lalu',
      'icon': Icons.celebration_rounded,
      'color': Colors.purple,
      'unread': false,
      'category': 'Info',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Notifikasi',
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                for (var n in _notifications) {
                  n['unread'] = false;
                }
              });
            },
            child: const Text(
              'Baca Semua',
              style: TextStyle(color: AppColors.white, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: _notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_off_outlined, size: 70, color: AppColors.grey300),
                  const SizedBox(height: 16),
                  const Text('Belum ada notifikasi', style: AppTextStyles.heading3),
                  const SizedBox(height: 6),
                  const Text('Pemberitahuan terkait perjalanan akan tampil di sini', style: AppTextStyles.bodySecondary),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              itemCount: _notifications.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = _notifications[index];
                final bool unread = item['unread'] as bool;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: unread ? AppColors.white : AppColors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: unread ? AppColors.accentBlue.withValues(alpha: 0.3) : AppColors.grey200,
                      width: unread ? 1.5 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon Circle
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: (item['color'] as Color).withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          item['icon'] as IconData,
                          color: item['color'] as Color,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Text Content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item['title'] as String,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (unread)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.only(left: 6),
                                    decoration: const BoxDecoration(
                                      color: AppColors.accentBlue,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item['desc'] as String,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item['time'] as String,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.grey400,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
