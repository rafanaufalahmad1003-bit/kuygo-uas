/// ──────────────────────────────────────────────
/// PaymentStore – Menyimpan metode pembayaran aktif penumpang
/// ──────────────────────────────────────────────
class PaymentMethodOption {
  final String id;
  final String name;
  final String subtitle;

  const PaymentMethodOption({
    required this.id,
    required this.name,
    required this.subtitle,
  });
}

class PaymentStore {
  PaymentStore._();
  static final PaymentStore instance = PaymentStore._();

  static const List<PaymentMethodOption> methods = [
    PaymentMethodOption(
      id: 'qris',
      name: 'QRIS',
      subtitle: 'Scan QR via Midtrans (GoPay, OVO, DANA, M-Banking)',
    ),
    PaymentMethodOption(
      id: 'gopay',
      name: 'GoPay',
      subtitle: 'Bayar instan lewat saldo GoPay',
    ),
    PaymentMethodOption(
      id: 'dana',
      name: 'Dana',
      subtitle: 'Bayar cepat lewat dompet DANA',
    ),
    PaymentMethodOption(
      id: 'transfer_bank',
      name: 'Transfer bank',
      subtitle: 'Virtual Account Bank Syariah / Nasional',
    ),
    PaymentMethodOption(
      id: 'tunai',
      name: 'Tunai',
      subtitle: 'Bayar langsung ke driver',
    ),
  ];

  String selectedId = 'tunai';

  PaymentMethodOption get selectedMethod {
    return methods.firstWhere(
      (m) => m.id == selectedId,
      orElse: () => methods.last,
    );
  }

  void select(String id) {
    selectedId = id;
  }
}
