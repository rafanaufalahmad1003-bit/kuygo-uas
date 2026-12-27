/// ChatHistoryStore – In-memory + Firestore chat session & message storage
/// Menyimpan seluruh sesi chat penumpang ↔ driver
import 'firebase_service.dart';

class ChatMessage {
  final String text;
  final bool isMe;
  final String time;
  final String? clientId;

  const ChatMessage({
    required this.text,
    required this.isMe,
    required this.time,
    this.clientId,
  });
}

class ChatSession {
  final String id;
  final String driverName;
  final String passengerName;
  final String vehicleInfo;
  final String plateNumber;
  final String route;
  final DateTime createdAt;
  final List<ChatMessage> messages;

  ChatSession({
    required this.id,
    required this.driverName,
    this.passengerName = 'Taki',
    required this.vehicleInfo,
    required this.plateNumber,
    required this.route,
    required this.createdAt,
    List<ChatMessage>? messages,
  }) : messages = messages ?? [];

  /// Pesan terakhir untuk preview di daftar riwayat
  String get lastMessagePreview =>
      messages.isNotEmpty ? messages.last.text : 'Belum ada pesan';

  /// Waktu pesan terakhir
  String get lastMessageTime =>
      messages.isNotEmpty ? messages.last.time : '';

  /// Jumlah pesan yang belum dibaca oleh penumpang (pesan driver terakhir)
  int get unreadCount {
    int count = 0;
    for (int i = messages.length - 1; i >= 0; i--) {
      if (!messages[i].isMe) {
        count++;
      } else {
        break;
      }
    }
    return count;
  }

  /// Jumlah pesan yang belum dibaca oleh driver (pesan penumpang terakhir)
  int get driverUnreadCount {
    int count = 0;
    for (int i = messages.length - 1; i >= 0; i--) {
      if (messages[i].isMe) {
        count++;
      } else {
        break;
      }
    }
    return count;
  }
}

/// Singleton store – accessible globally
class ChatHistoryStore {
  ChatHistoryStore._();
  static final ChatHistoryStore instance = ChatHistoryStore._();

  final List<ChatSession> _sessions = [];

  List<ChatSession> get sessions => List.unmodifiable(_sessions);

  /// Buat sesi baru, kembalikan session-nya
  ChatSession createSession({
    required String driverName,
    String passengerName = 'Taki',
    required String vehicleInfo,
    required String plateNumber,
    required String route,
  }) {
    final session = ChatSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      driverName: driverName,
      passengerName: passengerName,
      vehicleInfo: vehicleInfo,
      plateNumber: plateNumber,
      route: route,
      createdAt: DateTime.now(),
    );
    _sessions.insert(0, session);
    FirebaseService.instance.syncChatSession(
      sessionId: session.id,
      driverName: session.driverName,
      passengerName: session.passengerName,
      vehicleInfo: session.vehicleInfo,
      plateNumber: session.plateNumber,
      route: session.route,
    );
    return session;
  }

  /// Cari session berdasarkan id
  ChatSession? getSession(String id) {
    for (final s in _sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Tambah pesan ke sesi dan sinkronkan ke Firestore jika aktif
  void addMessage(String sessionId, ChatMessage message) {
    final session = getSession(sessionId);
    session?.messages.add(message);
    FirebaseService.instance.syncChatMessage(
      sessionId: sessionId,
      text: message.text,
      isPassenger: message.isMe,
      time: message.time,
      clientId: message.clientId,
    );
  }

  /// Tambah pesan hanya ke daftar lokal (untuk preview riwayat chat).
  void appendLocalMessage(String sessionId, ChatMessage message) {
    final session = getSession(sessionId);
    session?.messages.add(message);
  }

  /// Tambah sample data untuk demo
  void ensureSampleData() {
    if (_sessions.isNotEmpty) return;

    final sample1 = ChatSession(
      id: 'sample_1',
      driverName: 'Ahmad Rizky',
      vehicleInfo: 'Honda Vario 150 (Hitam)',
      plateNumber: 'BL 4567 KY',
      route: 'UNIMAL ➔ Suzuya Mall',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      messages: [
        const ChatMessage(
          text: 'Halo kak! Saya driver KuyGo Anda. Sedang menuju ke titik jemput.',
          isMe: false,
          time: '10:01',
        ),
        const ChatMessage(
          text: 'Saya sudah di depan gerbang utama UNIMAL',
          isMe: true,
          time: '10:02',
        ),
        const ChatMessage(
          text: 'Siap kak, 2 menit lagi saya sampai!',
          isMe: false,
          time: '10:03',
        ),
        const ChatMessage(
          text: 'Oke siap pak, terima kasih!',
          isMe: true,
          time: '10:04',
        ),
        const ChatMessage(
          text: 'Sama-sama kak! Tetap hati-hati ya.',
          isMe: false,
          time: '10:04',
        ),
      ],
    );

    final sample2 = ChatSession(
      id: 'sample_2',
      driverName: 'Budi Santoso',
      vehicleInfo: 'Yamaha NMAX (Biru)',
      plateNumber: 'BL 1234 AB',
      route: 'UNIMAL ➔ Terminal Lhokseumawe',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      messages: [
        const ChatMessage(
          text: 'Halo kak, driver KuyGo di sini. Saya sedang di jalan ya.',
          isMe: false,
          time: '08:30',
        ),
        const ChatMessage(
          text: 'Saya tunggu di dekat Gedung Rektorat ya',
          isMe: true,
          time: '08:31',
        ),
        const ChatMessage(
          text: 'Baik kak, sudah saya lihat di GPS. Sebentar lagi sampai!',
          isMe: false,
          time: '08:32',
        ),
      ],
    );

    _sessions.addAll([sample1, sample2]);
  }
}
