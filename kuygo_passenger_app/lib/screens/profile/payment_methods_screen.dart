import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/payment_store.dart';
import '../../core/services/ride_booking_store.dart';
import 'midtrans_webview_screen.dart';

class PaymentMethodsScreen extends StatefulWidget {
  final String totalAmount;
  final bool isCheckout;
  final String? nextRoute;

  const PaymentMethodsScreen({
    super.key,
    this.totalAmount = 'Rp 12.000',
    this.isCheckout = false,
    this.nextRoute,
  });

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  static const Color _navy = Color(0xFF0B2D5B);
  static const Color _accent = Color(0xFF2F6BFF);
  static const Color _bg = Color(0xFFF7F9FC);
  static const Color _border = Color(0xFFDDE3ED);
  static const Color _textDark = Color(0xFF172033);

  late String _selectedId;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _selectedId = PaymentStore.instance.selectedId;
  }

  IconData _iconFor(String id) {
    switch (id) {
      case 'qris':
        return Icons.qr_code_2_rounded;
      case 'gopay':
        return Icons.account_balance_wallet_rounded;
      case 'dana':
        return Icons.wallet_rounded;
      case 'transfer_bank':
        return Icons.account_balance_rounded;
      case 'tunai':
      default:
        return Icons.payments_rounded;
    }
  }

  Color _iconColorFor(String id) {
    switch (id) {
      case 'qris':
        return const Color(0xFF2962FF);
      case 'gopay':
        return const Color(0xFF00AED6);
      case 'dana':
        return const Color(0xFF118EEA);
      case 'transfer_bank':
        return _navy;
      case 'tunai':
      default:
        return const Color(0xFF10B981);
    }
  }

  ({bool isCheckout, String totalAmount, String? nextRoute}) _resolveRouteArgs() {
    final routeArg = ModalRoute.of(context)?.settings.arguments;
    if (routeArg is Map<String, dynamic>) {
      final total = routeArg['totalAmount'];
      final checkout = routeArg['isCheckout'];
      final next = routeArg['nextRoute'];
      return (
        isCheckout: checkout is bool ? checkout : widget.isCheckout,
        totalAmount:
            total is String && total.isNotEmpty ? total : widget.totalAmount,
        nextRoute: next is String && next.isNotEmpty ? next : widget.nextRoute,
      );
    }
    if (routeArg is String && routeArg.isNotEmpty) {
      return (
        isCheckout: true,
        totalAmount: routeArg,
        nextRoute: widget.nextRoute,
      );
    }
    return (
      isCheckout: widget.isCheckout,
      totalAmount: widget.totalAmount,
      nextRoute: widget.nextRoute,
    );
  }

  void _confirmPaymentMethod() {
    final chosen = PaymentStore.methods.firstWhere(
      (m) => m.id == _selectedId,
      orElse: () => PaymentStore.methods.last,
    );
    final resolved = _resolveRouteArgs();

    if (!resolved.isCheckout) {
      PaymentStore.instance.select(chosen.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Metode pembayaran utama diubah ke ${chosen.name}'),
          backgroundColor: _navy,
        ),
      );
      Navigator.pop(context, chosen);
      return;
    }

    if (chosen.id == 'tunai') {
      _finalizePaymentSelection(chosen, totalOverride: resolved.totalAmount);
      return;
    }

    _showPaymentConfirmationOverlay(chosen, totalText: resolved.totalAmount);
  }

  Future<void> _finalizePaymentSelection(
    PaymentMethodOption chosen, {
    String? totalOverride,
  }) async {
    if (_processing) return;
    final totalText = totalOverride ?? _resolveRouteArgs().totalAmount;
    final booking = RideBookingStore.instance;
    final orderId = booking.orderId;

    PaymentStore.instance.select(chosen.id);

    if (orderId == null) {
      _goToSuccess(chosen, totalText, booking);
      return;
    }

    setState(() => _processing = true);
    try {
      final resolvedNextRoute = _resolveRouteArgs().nextRoute;
      if (chosen.id == 'tunai') {
        final isPreTrip = resolvedNextRoute == AppConstants.rideTrackingRoute;
        await ApiService.instance.payOrder(
          orderId: orderId,
          paymentMethod: chosen.id,
          paymentStatus: isPreTrip ? 'unpaid' : 'paid',
        );
        if (!mounted) return;
        _goToSuccess(chosen, totalText, booking, nextRoute: resolvedNextRoute);
        return;
      }

      final res = await ApiService.instance.requestSnapPayment(
        orderId: orderId,
        paymentMethod: chosen.id,
      );
      if (!mounted) return;
      if (!res.success) {
        _showPaymentError(res.errorMessage ?? 'Gagal memulai pembayaran');
        return;
      }

      final data = res.data ?? const <String, dynamic>{};
      if (data['already_paid'] == true || data['simulated'] == true) {
        _goToSuccess(chosen, totalText, booking);
        return;
      }

      final redirectUrl = data['redirect_url'] as String?;
      if (redirectUrl == null || redirectUrl.isEmpty) {
        _showPaymentError('Link pembayaran Midtrans tidak tersedia');
        return;
      }

      await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => MidtransWebViewScreen(redirectUrl: redirectUrl),
        ),
      );
      if (!mounted) return;

      final synced = await ApiService.instance.syncPaymentStatus(orderId);
      if (!mounted) return;
      final order = synced ?? await ApiService.instance.fetchOrder(orderId);
      if (!mounted) return;
      if (order?['payment_status'] == 'paid') {
        _goToSuccess(chosen, totalText, booking);
      } else {
        _showPaymentError(
          'Pembayaran belum terkonfirmasi. Cek riwayat setelah pembayaran selesai.',
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  void _showPaymentError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: _navy),
    );
  }

  void _goToSuccess(
    PaymentMethodOption chosen,
    String totalText,
    RideBookingStore booking, {
    String? nextRoute,
  }) {
    final resolvedNext = nextRoute ?? _resolveRouteArgs().nextRoute;
    final isCashPreTrip =
        chosen.id == 'tunai' && resolvedNext == AppConstants.rideTrackingRoute;
    final status = isCashPreTrip ? 'pending_cash' : 'paid';

    booking.setPaymentSelection(
      methodId: chosen.id,
      methodName: chosen.name,
      status: status,
    );

    if (!isCashPreTrip) {
      FirebaseService.instance.recordPayment(
        paymentMethodId: chosen.id,
        paymentMethodName: chosen.name,
        totalAmount: totalText,
        orderId: booking.orderCode,
        driverUid: booking.driverUid,
      );
    }
    final docId = booking.firestoreOrderId;
    if (docId != null && docId.isNotEmpty) {
      FirebaseService.instance.updateOrderPaymentStatus(
        orderDocId: docId,
        paymentStatus: status,
        paymentMethodId: chosen.id,
        paymentMethodName: chosen.name,
      );
    }

    if (isCashPreTrip) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pembayaran Tunai dipilih. Silakan bayar langsung ke driver.'),
          backgroundColor: _navy,
        ),
      );
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppConstants.rideTrackingRoute,
        (route) => route.settings.name == AppConstants.homeRoute || route.isFirst,
      );
      return;
    }

    Navigator.pushNamedAndRemoveUntil(
      context,
      AppConstants.paymentSuccessRoute,
      (route) => route.settings.name == AppConstants.homeRoute || route.isFirst,
      arguments: {
        'totalAmount': totalText,
        'methodName': chosen.name,
        if (resolvedNext != null) 'nextRoute': resolvedNext,
      },
    );
  }

  void _showPaymentConfirmationOverlay(
    PaymentMethodOption method, {
    required String totalText,
  }) {

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(ctx).padding.bottom + 20,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Bayar dengan ${method.name}',
                style: const TextStyle(
                  color: _textDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Kamu akan diarahkan ke ${method.name} untuk menyelesaikan pembayaran',
                style: const TextStyle(
                  color: Color(0xFF7B8494),
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Total pembayaran',
                style: TextStyle(
                  color: Color(0xFF7B8494),
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                totalText,
                style: const TextStyle(
                  color: _textDark,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (!mounted) return;
                    _finalizePaymentSelection(method, totalOverride: totalText);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Lanjutkan ke ${method.name}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF7B8494),
                    minimumSize: const Size(80, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final isCheckout = _resolveRouteArgs().isCheckout;
    final selectedMethod = PaymentStore.methods.firstWhere(
      (m) => m.id == _selectedId,
      orElse: () => PaymentStore.methods.last,
    );

    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          // ── Curved Navy Header + Overlapping First Card ──
          Stack(
            clipBehavior: Clip.none,
            children: [
              // Navy curved background
              Container(
                width: double.infinity,
                height: topPadding + 168,
                decoration: const BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(36),
                    bottomRight: Radius.circular(36),
                  ),
                ),
                child: Stack(
                  children: [
                    // Decorative translucent blue circle
                    Positioned(
                      right: -24,
                      top: -53,
                      child: Opacity(
                        opacity: 0.30,
                        child: Container(
                          width: 175,
                          height: 175,
                          decoration: const ShapeDecoration(
                            color: _accent,
                            shape: OvalBorder(),
                          ),
                        ),
                      ),
                    ),
                    // Back button + Title
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, topPadding + 16, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Text(
                                  'Pilih metode Pembayaran',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Metode pembayaran',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── Payment Method Cards List ──
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -44),
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: PaymentStore.methods.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final method = PaymentStore.methods[index];
                  final isSelected = _selectedId == method.id;
                  final iconColor = _iconColorFor(method.id);

                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedId = method.id;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 62,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: ShapeDecoration(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(
                            width: 1.5,
                            color: isSelected ? _accent : _border,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: iconColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              _iconFor(method.id),
                              color: iconColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              method.name,
                              style: const TextStyle(
                                color: _textDark,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: isSelected ? _accent : const Color(0xFFB8C2D1),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // ── Bottom CTA Button ──
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _processing ? null : _confirmPaymentMethod,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _navy,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _navy.withValues(alpha: 0.6),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _processing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          !isCheckout
                              ? 'Simpan Metode Pembayaran'
                              : selectedMethod.id == 'tunai'
                                  ? 'Bayar dengan driver'
                                  : 'Bayar dengan ${selectedMethod.name}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
