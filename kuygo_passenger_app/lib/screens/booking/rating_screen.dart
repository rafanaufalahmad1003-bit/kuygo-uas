import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/ride_booking_store.dart';
import '../../core/widgets/curved_navy_header.dart';
import '../../core/widgets/custom_button.dart';

class RatingScreen extends StatefulWidget {
  const RatingScreen({super.key});

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  int _rating = 5;
  final TextEditingController _commentController = TextEditingController();
  final Set<String> _selectedTags = <String>{};
  bool _submitting = false;

  static const _quickTags = [
    'Ramah',
    'Tepat waktu',
    'Berkendara aman',
    'Kendaraan bersih',
    'Rute cepat',
  ];

  String get _ratingLabel {
    switch (_rating) {
      case 1:
        return 'Sangat kurang';
      case 2:
        return 'Kurang memuaskan';
      case 3:
        return 'Cukup baik';
      case 4:
        return 'Bagus & nyaman';
      case 5:
      default:
        return 'Sangat memuaskan!';
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final booking = RideBookingStore.instance;
    final typed = _commentController.text.trim();
    final combinedComment = [
      if (_selectedTags.isNotEmpty) _selectedTags.join(', '),
      if (typed.isNotEmpty) typed,
    ].join(' — ');
    final ok = await FirebaseService.instance.submitRating(
      rating: _rating,
      comment: combinedComment,
      driverName: booking.driverName,
      driverUid: booking.driverUid,
      orderId: booking.orderCode,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Terima kasih! Penilaian berhasil dikirim ke driver.'
              : 'Penilaian disimpan (mode lokal).',
        ),
        backgroundColor: ok ? AppColors.success : AppColors.primaryDark,
      ),
    );
    Navigator.pushNamedAndRemoveUntil(context, AppConstants.homeRoute, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Curved Navy Header (matching Figma Row 5 Screen 3) ──
            CurvedNavyHeader(
              title: '',
              showBackButton: true,
              bottomPadding: 32,
              child: Center(
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    const Text(
                      'Bagaimana perjalananmu?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Beri penilaian untuk pelayanan driver',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Driver Avatar Overlapping (matching Figma) ──
            Transform.translate(
              offset: const Offset(0, -32),
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryBlue,
                  border: Border.all(color: AppColors.white, width: 3),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8),
                  ],
                ),
                child: const Icon(Icons.person, color: AppColors.white, size: 44),
              ),
            ),

            Transform.translate(
              offset: const Offset(0, -16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Text(
                      RideBookingStore.instance.driverName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${RideBookingStore.instance.vehicleInfo} • ${RideBookingStore.instance.plateNumber}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 4),

            // ── 5 Stars Rating Bar (matching Figma) ──
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final starVal = index + 1;
                final isFilled = starVal <= _rating;

                return GestureDetector(
                  onTap: () => setState(() => _rating = starVal),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: isFilled ? const Color(0xFFF5C518) : AppColors.grey300,
                      size: 40,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 6),
            Text(
              _ratingLabel,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),

            const SizedBox(height: 16),

            // ── Quick Feedback Tags ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: _quickTags.map((tag) {
                  final active = _selectedTags.contains(tag);
                  return ChoiceChip(
                    label: Text(
                      tag,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: active ? AppColors.white : AppColors.primaryDark,
                      ),
                    ),
                    selected: active,
                    selectedColor: AppColors.primaryDark,
                    backgroundColor: AppColors.white,
                    side: BorderSide(
                      color: active ? AppColors.primaryDark : AppColors.grey200,
                    ),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedTags.add(tag);
                        } else {
                          _selectedTags.remove(tag);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // ── Comment Box (matching Figma) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.grey200),
                ),
                child: TextField(
                  controller: _commentController,
                  maxLines: 4,
                  style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Tulis komentar untuk driver (opsional)...',
                    hintStyle: TextStyle(fontSize: 12, color: AppColors.textHint),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // ── Kirim Button ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: CustomButton(
                text: 'Kirim',
                isLoading: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
            ),

            const SizedBox(height: 12),

            // Lewati Link
            TextButton(
              onPressed: () {
                Navigator.pushNamedAndRemoveUntil(context, AppConstants.homeRoute, (route) => false);
              },
              child: Text(
                'Lewati',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
