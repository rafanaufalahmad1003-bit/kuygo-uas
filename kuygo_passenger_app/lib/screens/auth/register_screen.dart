import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/services/api_service.dart';
import '../../core/services/firebase_service.dart';

/// KuyGo Multi-Step Registration Screen
///
/// 4-step registration flow:
///   Step 1 — Personal info (nama, email, telepon)
///   Step 2 — Password setup (password + konfirmasi) & buat akun Firebase
///   Step 3 — Verifikasi Email asli via Firebase Auth (link ke inbox)
///   Step 4 — Success confirmation
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // ── Constants ──
  static const Color _navyBlue = Color(0xFF0D2137);
  static const Color _greyText = Color(0xFF6B7280);
  static const Color _inputBorder = Color(0xFFE5E7EB);
  static const Color _inputFill = Color(0xFFF9FAFB);
  static const Color _successGreen = Color(0xFF10B981);

  // ── State ──
  int _currentStep = 0;
  final int _totalSteps = 4;
  final PageController _pageController = PageController();

  // Step 1 controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  // Step 2 controllers
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  // Step 3 state — Firebase email verification
  bool _isSubmitting = false;
  bool _verificationEmailSent = false;
  bool _checkingVerification = false;
  bool _resendingEmail = false;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ── Navigation & validation helpers ──

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _validateAndNextFromStep1() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phoneDigits = _phoneController.text.replaceAll(RegExp(r'\D'), '');

    if (name.isEmpty) {
      _showError('Nama lengkap wajib diisi.');
      return;
    }
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) {
      _showError('Masukkan format email yang valid.');
      return;
    }
    if (phoneDigits.length < 10) {
      _showError('Nomor telepon minimal 10 digit.');
      return;
    }
    _goToNextStep();
  }

  Future<void> _validateAndNextFromStep2() async {
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    if (password.length < 8) {
      _showError('Password minimal 8 karakter.');
      return;
    }
    if (!RegExp(r'[A-Z]').hasMatch(password) ||
        !RegExp(r'[a-z]').hasMatch(password)) {
      _showError('Password harus mengandung huruf besar dan huruf kecil.');
      return;
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      _showError('Password harus mengandung minimal 1 angka.');
      return;
    }
    if (password != confirm) {
      _showError('Konfirmasi password tidak cocok.');
      return;
    }
    await _registerAndSendVerificationEmail();
  }

  Future<void> _registerAndSendVerificationEmail() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final res = await FirebaseService.instance.registerPassenger(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    if (!res.success) {
      setState(() => _isSubmitting = false);
      _showError(res.errorMessage ?? 'Pendaftaran gagal');
      return;
    }

    unawaited(ApiService.instance.ensurePassenger(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
    ));

    var sent = false;
    final user = FirebaseService.instance.currentUser;
    if (user != null) {
      try {
        await user.sendEmailVerification();
        sent = true;
      } catch (e) {
        debugPrint('[KuyGo Auth] Gagal kirim email verifikasi: $e');
      }
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _verificationEmailSent = sent;
    });
    _goToNextStep();
  }

  Future<void> _checkEmailVerified() async {
    if (_checkingVerification) return;
    final user = FirebaseService.instance.currentUser;
    if (user == null) {
      _goToNextStep();
      return;
    }

    setState(() => _checkingVerification = true);
    try {
      await user.reload();
      final refreshed = FirebaseService.instance.currentUser;
      if (!mounted) return;
      if (refreshed?.emailVerified == true) {
        _goToNextStep();
      } else {
        _showError(
          'Email belum terverifikasi. Cek inbox/spam Anda lalu klik link verifikasi dari Firebase.',
        );
      }
    } catch (e) {
      if (mounted) _showError('Gagal memeriksa status verifikasi: $e');
    } finally {
      if (mounted) setState(() => _checkingVerification = false);
    }
  }

  Future<void> _resendVerificationEmail() async {
    if (_resendingEmail) return;
    final user = FirebaseService.instance.currentUser;
    if (user == null) {
      _showError('Akun belum tersedia. Silakan coba lagi.');
      return;
    }

    setState(() => _resendingEmail = true);
    try {
      await user.sendEmailVerification();
      if (!mounted) return;
      setState(() => _verificationEmailSent = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Link verifikasi baru telah dikirim ke ${_emailController.text.trim()}',
          ),
          backgroundColor: _successGreen,
        ),
      );
    } catch (e) {
      if (mounted) _showError('Gagal mengirim ulang email: $e');
    } finally {
      if (mounted) setState(() => _resendingEmail = false);
    }
  }

  Future<void> _handleGoogleRegister() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final res = await FirebaseService.instance.signInWithGoogle();

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res.success) {
      unawaited(ApiService.instance.ensurePassenger());
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage ?? 'Pendaftaran Google gagal')),
      );
    }
  }

  void _goToNextStep() {
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goToPreviousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pop(context);
    }
  }

  // ── Input decoration factory ──

  InputDecoration _buildInputDecoration({
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF9CA3AF),
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      prefixIcon: Icon(prefixIcon, color: _greyText, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _inputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _navyBlue, width: 1.5),
      ),
    );
  }

  // ── Build ──

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: _navyBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _goToPreviousStep,
        ),
        title: const Text(
          'Pendaftaran',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Step indicator
          _buildStepIndicator(),

          // Page content
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStep1PersonalInfo(),
                _buildStep2Password(),
                _buildStep3OTP(),
                _buildStep4Success(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Step Indicator ──

  Widget _buildStepIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_totalSteps, (index) {
          final bool isActive = index <= _currentStep;
          final bool isCurrent = index == _currentStep;
          return Row(
            children: [
              // Dot
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: isCurrent ? 32 : 12,
                height: 12,
                decoration: BoxDecoration(
                  color: isActive ? _navyBlue : const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              // Spacing between dots
              if (index < _totalSteps - 1) const SizedBox(width: 8),
            ],
          );
        }),
      ),
    );
  }

  // ── Step 1: Personal Information ──

  Widget _buildStep1PersonalInfo() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),

          const Text(
            'Informasi Pribadi',
            style: TextStyle(
              color: _navyBlue,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Lengkapi data diri Anda untuk memulai',
            style: TextStyle(color: _greyText, fontSize: 14),
          ),

          const SizedBox(height: 28),

          // Nama Lengkap
          _buildFieldLabel('Nama Lengkap'),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: _buildInputDecoration(
              hint: 'Masukkan nama lengkap',
              prefixIcon: Icons.person_outline,
            ),
          ),

          const SizedBox(height: 20),

          // Email
          _buildFieldLabel('Email'),
          const SizedBox(height: 8),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: _buildInputDecoration(
              hint: 'contoh@email.com',
              prefixIcon: Icons.email_outlined,
            ),
          ),

          const SizedBox(height: 20),

          // Nomor Telepon
          _buildFieldLabel('Nomor Telepon'),
          const SizedBox(height: 8),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: _buildInputDecoration(
              hint: '+62 812 3456 7890',
              prefixIcon: Icons.phone_outlined,
            ),
          ),

          const SizedBox(height: 36),

          // Selanjutnya button
          _buildPrimaryButton(
            label: 'Selanjutnya',
            onPressed: _validateAndNextFromStep1,
          ),

          const SizedBox(height: 16),

          // Divider "atau"
          Row(
            children: [
              Expanded(child: Divider(color: _inputBorder)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'atau',
                  style: TextStyle(color: _greyText, fontSize: 13),
                ),
              ),
              Expanded(child: Divider(color: _inputBorder)),
            ],
          ),

          const SizedBox(height: 16),

          // Daftar dengan Google
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: _isSubmitting ? null : _handleGoogleRegister,
              style: OutlinedButton.styleFrom(
                foregroundColor: _navyBlue,
                side: const BorderSide(color: _inputBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: const Icon(Icons.g_mobiledata_rounded, size: 26),
              label: const Text('Daftar dengan Google'),
            ),
          ),

          const SizedBox(height: 20),

          // Redirect to login
          _buildLoginRedirect(),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ── Step 2: Password ──

  Widget _buildStep2Password() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),

          const Text(
            'Buat Password',
            style: TextStyle(
              color: _navyBlue,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Buat password yang kuat untuk keamanan akun',
            style: TextStyle(color: _greyText, fontSize: 14),
          ),

          const SizedBox(height: 28),

          // Password
          _buildFieldLabel('Password'),
          const SizedBox(height: 8),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            onChanged: (_) => setState(() {}),
            decoration: _buildInputDecoration(
              hint: 'Minimal 8 karakter',
              prefixIcon: Icons.lock_outline,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _greyText,
                  size: 20,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Konfirmasi Password
          _buildFieldLabel('Konfirmasi Password'),
          const SizedBox(height: 8),
          TextField(
            controller: _confirmPasswordController,
            obscureText: _obscureConfirm,
            decoration: _buildInputDecoration(
              hint: 'Ulangi password',
              prefixIcon: Icons.lock_outline,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _greyText,
                  size: 20,
                ),
                onPressed: () {
                  setState(() => _obscureConfirm = !_obscureConfirm);
                },
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Password requirements hint
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Password harus memenuhi:',
                  style: TextStyle(
                    color: _navyBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                _buildPasswordRequirement(
                  'Minimal 8 karakter',
                  met: _passwordController.text.length >= 8,
                ),
                _buildPasswordRequirement(
                  'Mengandung huruf besar & kecil',
                  met: RegExp(r'[A-Z]').hasMatch(_passwordController.text) &&
                      RegExp(r'[a-z]').hasMatch(_passwordController.text),
                ),
                _buildPasswordRequirement(
                  'Mengandung angka',
                  met: RegExp(r'[0-9]').hasMatch(_passwordController.text),
                ),
              ],
            ),
          ),

          const SizedBox(height: 36),

          _buildPrimaryButton(
            label: _isSubmitting ? 'Mendaftarkan...' : 'Daftar & Kirim Verifikasi',
            onPressed: _isSubmitting ? () {} : _validateAndNextFromStep2,
          ),

          const SizedBox(height: 20),
          _buildLoginRedirect(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ── Step 3: Real Firebase Email Verification ──

  Widget _buildStep3OTP() {
    final email = _emailController.text.trim();
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 16),

          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7FF),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.mark_email_read_outlined,
              size: 40,
              color: _navyBlue,
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Verifikasi Email Anda',
            style: TextStyle(
              color: _navyBlue,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _verificationEmailSent
                ? 'Link verifikasi resmi dari Firebase telah dikirim ke:\n$email'
                : 'Akun Anda berhasil dibuat!\nSilakan kirim ulang link verifikasi ke:\n$email',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _greyText, fontSize: 14, height: 1.5),
          ),

          const SizedBox(height: 24),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD6E6FA)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Langkah Verifikasi:',
                  style: TextStyle(
                    color: _navyBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  '1. Buka inbox email Anda (cek folder Spam/Promosi jika belum ada).\n'
                  '2. Klik link verifikasi dari KuyGo / Firebase.\n'
                  '3. Kembali ke aplikasi dan tekan tombol di bawah.',
                  style: TextStyle(
                    color: _greyText,
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          _buildPrimaryButton(
            label: _checkingVerification
                ? 'Memeriksa...'
                : 'Saya Sudah Verifikasi Email',
            onPressed: _checkingVerification ? () {} : _checkEmailVerified,
          ),

          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _resendingEmail ? null : _resendVerificationEmail,
              style: OutlinedButton.styleFrom(
                foregroundColor: _navyBlue,
                side: const BorderSide(color: _inputBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                _resendingEmail ? 'Mengirim...' : 'Kirim Ulang Link Verifikasi',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),

          const SizedBox(height: 12),

          TextButton(
            onPressed: _goToNextStep,
            child: const Text(
              'Lewati & Verifikasi Nanti',
              style: TextStyle(
                color: _greyText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ── Step 4: Success ──

  Widget _buildStep4Success() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Success checkmark
          Container(
            width: 100,
            height: 100,
            decoration: const BoxDecoration(
              color: _successGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 56,
            ),
          ),

          const SizedBox(height: 28),

          const Text(
            'Pendaftaran Berhasil!',
            style: TextStyle(
              color: _navyBlue,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Akun Anda telah berhasil dibuat.\nSilakan masuk untuk mulai menggunakan KuyGo.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _greyText,
              fontSize: 14,
              height: 1.6,
            ),
          ),

          const SizedBox(height: 40),

          _buildPrimaryButton(
            label: 'Mulai Gunakan KuyGo',
            onPressed: () {
              final nextRoute = FirebaseService.instance.currentUser != null
                  ? '/home'
                  : '/login';
              Navigator.pushNamedAndRemoveUntil(
                context,
                nextRoute,
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Reusable widgets ──

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: _navyBlue.withValues(alpha: 0.85),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _navyBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _buildPasswordRequirement(String text, {bool met = false}) {
    final color = met ? _successGreen : _greyText;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            met ? Icons.check_circle : Icons.check_circle_outline,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: met ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginRedirect() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Sudah punya akun? ',
            style: TextStyle(color: _greyText, fontSize: 14),
          ),
          GestureDetector(
            onTap: () {
              Navigator.pushNamed(context, '/login');
            },
            child: const Text(
              'Masuk',
              style: TextStyle(
                color: _navyBlue,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}