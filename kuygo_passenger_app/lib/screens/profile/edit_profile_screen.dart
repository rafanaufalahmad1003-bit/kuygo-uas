import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/firebase_service.dart';
import '../../core/widgets/custom_app_bar.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _dobController;

  String _selectedGender = 'Laki-laki';
  bool _isLoading = false;
  bool _loadingProfile = true;

  Uint8List? _photoBytes;
  String? _photoBase64;
  String? _photoUrl;
  bool _removePhoto = false;

  @override
  void initState() {
    super.initState();
    final user = FirebaseService.instance.currentUser;
    _nameController = TextEditingController(text: user?.displayName ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _phoneController = TextEditingController(text: user?.phoneNumber ?? '');
    _dobController = TextEditingController(text: '');
    _photoUrl = user?.photoURL;
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final data = await FirebaseService.instance.getPassengerProfile();
    if (!mounted) return;
    if (data != null) {
      if ((data['name'] ?? '').toString().isNotEmpty) {
        _nameController.text = data['name'].toString();
      }
      if ((data['email'] ?? '').toString().isNotEmpty) {
        _emailController.text = data['email'].toString();
      }
      if ((data['phone'] ?? '').toString().isNotEmpty) {
        _phoneController.text = data['phone'].toString();
      }
      if ((data['dob'] ?? '').toString().isNotEmpty) {
        _dobController.text = data['dob'].toString();
      }
      if ((data['gender'] ?? '').toString().isNotEmpty) {
        _selectedGender = data['gender'].toString();
      }
      final b64 = data['photoBase64']?.toString();
      if (b64 != null && b64.isNotEmpty) {
        try {
          _photoBytes = base64Decode(b64);
          _photoBase64 = b64;
        } catch (_) {}
      }
      if ((data['photoUrl'] ?? '').toString().isNotEmpty) {
        _photoUrl = data['photoUrl'].toString();
      }
    }
    setState(() => _loadingProfile = false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoBase64 = base64Encode(bytes);
        _removePhoto = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto dipilih! Tekan "Simpan Perubahan" untuk menyimpan ke Firebase.'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka foto: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showChangePhotoModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Ganti Foto Profil',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primaryDark),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.accentBlue),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              title: const Text('Hapus Foto Profil', style: TextStyle(color: AppColors.error)),
              onTap: () {
                Navigator.pop(ctx);
                setState(() {
                  _photoBytes = null;
                  _photoBase64 = null;
                  _photoUrl = null;
                  _removePhoto = true;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false) || _isLoading) return;
    setState(() => _isLoading = true);

    final res = await FirebaseService.instance.updatePassengerProfile(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      dob: _dobController.text.trim(),
      gender: _selectedGender,
      photoBase64: _photoBase64,
      removePhoto: _removePhoto,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil & foto berhasil disimpan ke Firebase!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.errorMessage ?? 'Gagal menyimpan profil.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  ImageProvider? _avatarImage() {
    if (_photoBytes != null) return MemoryImage(_photoBytes!);
    if (!_removePhoto && _photoUrl != null && _photoUrl!.isNotEmpty) {
      return NetworkImage(_photoUrl!);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final avatarImg = _avatarImage();
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: const CustomAppBar(
        title: 'Ubah Profil',
        showBackButton: true,
      ),
      body: _loadingProfile
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Avatar with Edit Action ──
                    Center(
                      child: GestureDetector(
                        onTap: _showChangePhotoModal,
                        child: Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Container(
                              width: 104,
                              height: 104,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primaryBlue.withValues(alpha: 0.15),
                                border: Border.all(color: AppColors.primaryDark, width: 2),
                                image: avatarImg != null
                                    ? DecorationImage(image: avatarImg, fit: BoxFit.cover)
                                    : null,
                              ),
                              child: avatarImg == null
                                  ? const Center(
                                      child: Icon(
                                        Icons.person_rounded,
                                        size: 56,
                                        color: AppColors.primaryDark,
                                      ),
                                    )
                                  : null,
                            ),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryDark,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.white, width: 2),
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 16,
                                color: AppColors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: _showChangePhotoModal,
                        child: const Text('Ganti Foto Profil'),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ── Fields ──
                    CustomTextField(
                      controller: _nameController,
                      label: 'Nama Lengkap',
                      hintText: 'Masukkan nama lengkap',
                      prefixIcon: Icons.person_outline_rounded,
                      validator: (v) => (v == null || v.isEmpty) ? 'Nama wajib diisi' : null,
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _emailController,
                      label: 'Email',
                      hintText: 'contoh@email.com',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _phoneController,
                      label: 'Nomor Telepon',
                      hintText: '+62 812-3456-7890',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _dobController,
                      label: 'Tanggal Lahir',
                      hintText: 'DD Bulan YYYY',
                      prefixIcon: Icons.calendar_today_outlined,
                    ),
                    const SizedBox(height: 16),

                    // Gender selector
                    const Text(
                      'Jenis Kelamin',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _buildGenderChip('Laki-laki', Icons.male_rounded),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildGenderChip('Perempuan', Icons.female_rounded),
                        ),
                      ],
                    ),

                    const SizedBox(height: 36),

                    // Save Button
                    CustomButton(
                      text: 'Simpan Perubahan',
                      isLoading: _isLoading,
                      onPressed: _saveProfile,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildGenderChip(String label, IconData icon) {
    final isSelected = _selectedGender == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedGender = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryDark.withValues(alpha: 0.08) : AppColors.grey50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryDark : AppColors.grey200,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: isSelected ? AppColors.primaryDark : AppColors.grey500),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
