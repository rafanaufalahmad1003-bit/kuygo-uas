import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/services/chat_history_store.dart';
import '../../core/services/firebase_service.dart';
import '../../core/theme/app_theme.dart';

class _ChatMessage {
  final String text;
  final bool isMe;
  final String time;
  final String? clientId;

  const _ChatMessage({
    required this.text,
    required this.isMe,
    required this.time,
    this.clientId,
  });
}

const _welcomeMessage = _ChatMessage(
  text: 'Halo kak! Saya driver KuyGo Anda. Sedang menuju ke titik jemput ya kak.',
  isMe: false,
  time: '12:01',
);

/// ─────────────────────────────────────────────────────────────────────────────
/// PassengerChatScreen: Room Chat Interaktif Real-time Penumpang & Driver
/// Terhubung ke Firestore (chats/{sessionId}/messages) untuk chat lintas
/// perangkat; otomatis fallback ke simulasi lokal bila Firebase offline.
/// ─────────────────────────────────────────────────────────────────────────────
class PassengerChatScreen extends StatefulWidget {
  final String driverName;
  final String vehicleInfo;
  final String plateNumber;
  final String? sessionId;
  final String? routeLabel;

  const PassengerChatScreen({
    super.key,
    this.driverName = 'Ahmad Rizky',
    this.vehicleInfo = 'Honda Vario 150 (Hitam)',
    this.plateNumber = 'BL 4567 KY',
    this.sessionId,
    this.routeLabel,
  });

  @override
  State<PassengerChatScreen> createState() => _PassengerChatScreenState();
}

class _PassengerChatScreenState extends State<PassengerChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isDriverTyping = false;
  bool _realtime = false;
  late String _sessionId;
  late String _routeLabel;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatSub;

  final List<_ChatMessage> _messages = [_welcomeMessage];
  final List<_ChatMessage> _pending = [];

  final List<String> _quickChips = [
    'Saya sudah di depan gerbang utama UNIMAL',
    'Sesuai titik di peta ya mas',
    'Saya tunggu di dekat Gedung Rektorat',
    'Saya pakai jaket hitam & bawa ransel',
    'Bisa agak dipercepat mas? Mau masuk kelas',
    'Oke siap pak, terima kasih!',
  ];

  @override
  void initState() {
    super.initState();
    _setupSession();
  }

  void _setupSession() {
    final store = ChatHistoryStore.instance;
    store.ensureSampleData();

    ChatSession? session;
    if (widget.sessionId != null && widget.sessionId!.isNotEmpty) {
      _sessionId = widget.sessionId!;
      session = store.getSession(_sessionId);
    } else {
      for (final s in store.sessions) {
        if (s.driverName == widget.driverName) {
          session = s;
          break;
        }
      }
      session ??= store.createSession(
        driverName: widget.driverName,
        passengerName: _currentPassengerName(),
        vehicleInfo: widget.vehicleInfo,
        plateNumber: widget.plateNumber,
        route: widget.routeLabel ?? 'UNIMAL ➔ Suzuya Mall',
      );
      _sessionId = session.id;
    }

    _routeLabel = widget.routeLabel ??
        session?.route ??
        'Kampus Bukit Indah UNIMAL ➔ Suzuya Mall Lhokseumawe';

    final fb = FirebaseService.instance;
    if (!fb.isInitialized || fb.currentUid == null) {
      _realtime = false;
      return;
    }

    _realtime = true;
    final passengerName = (session?.passengerName.isNotEmpty ?? false)
        ? session!.passengerName
        : _currentPassengerName();
    unawaited(fb.syncChatSession(
      sessionId: _sessionId,
      driverName: widget.driverName,
      passengerName: passengerName,
      vehicleInfo: widget.vehicleInfo,
      plateNumber: widget.plateNumber,
      route: _routeLabel,
    ));
    _chatSub = fb.watchChatMessages(_sessionId)?.listen(
      _onChatSnapshot,
      onError: (Object e) {
        debugPrint('[KuyGo Chat] Listener gagal: $e');
        if (mounted) setState(() => _realtime = false);
      },
    );
  }

  String _currentPassengerName() {
    final user = FirebaseService.instance.currentUser;
    final name = (user?.displayName ?? '').trim();
    if (name.isNotEmpty) return name;
    final email = (user?.email ?? '').trim();
    if (email.contains('@')) return email.split('@').first;
    return 'Taki';
  }

  int _docMillis(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    for (final key in ['sentAt', 'createdAt']) {
      final v = data[key];
      if (v is Timestamp) return v.millisecondsSinceEpoch;
      if (v is DateTime) return v.millisecondsSinceEpoch;
    }
    return doc.metadata.hasPendingWrites
        ? DateTime.now().millisecondsSinceEpoch
        : 0;
  }

  void _onChatSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final docs = snapshot.docs.toList()
      ..sort((a, b) => _docMillis(a).compareTo(_docMillis(b)));
    final remote = <_ChatMessage>[];
    final remoteClientIds = <String>{};
    for (final doc in docs) {
      final data = doc.data();
      final text = (data['text'] ?? '').toString();
      if (text.isEmpty) continue;
      final role = data['senderRole']?.toString() ??
          (data['isMe'] == true ? 'passenger' : 'driver');
      final clientId = data['clientId'] as String?;
      if (clientId != null) remoteClientIds.add(clientId);
      remote.add(_ChatMessage(
        text: text,
        isMe: role == 'passenger',
        time: (data['time'] ?? '').toString(),
        clientId: clientId,
      ));
    }
    if (!mounted) return;
    setState(() {
      _pending.removeWhere((m) => remoteClientIds.contains(m.clientId));
      _messages
        ..clear()
        ..add(_welcomeMessage)
        ..addAll(remote)
        ..addAll(_pending);
    });
    _scrollToBottom();
  }

  @override
  void dispose() {
    _chatSub?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage(String text) {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return;

    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final clientId = 'c${now.microsecondsSinceEpoch}';
    final msg = _ChatMessage(
      text: cleanText,
      isMe: true,
      time: timeStr,
      clientId: clientId,
    );

    setState(() {
      _messages.add(msg);
      if (_realtime) _pending.add(msg);
    });
    _textController.clear();
    _scrollToBottom();

    if (_realtime) {
      ChatHistoryStore.instance.appendLocalMessage(
        _sessionId,
        ChatMessage(
          text: cleanText,
          isMe: true,
          time: timeStr,
          clientId: clientId,
        ),
      );
      unawaited(FirebaseService.instance.syncChatMessage(
        sessionId: _sessionId,
        text: cleanText,
        isPassenger: true,
        time: timeStr,
        clientId: clientId,
      ));
      return;
    }

    // Fallback offline: simulasi balasan driver
    _simulateDriverReply(cleanText);
  }

  void _simulateDriverReply(String userMsg) {
    setState(() {
      _isDriverTyping = true;
    });
    _scrollToBottom();

    Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;

      final lower = userMsg.toLowerCase();
      String reply;

      if (lower.contains('gerbang') || lower.contains('rektorat') || lower.contains('kampus')) {
        reply = 'Siap kak, 2 menit lagi saya belok masuk ke area kampus UNIMAL ya!';
      } else if (lower.contains('cepat') || lower.contains('kelas') || lower.contains('kuliah')) {
        reply = 'Baik kak, ini saya agak percepat lewat jalur lurus biar nggak telat kuliah!';
      } else if (lower.contains('titik') || lower.contains('peta')) {
        reply = 'Oke siap kak, titiknya sudah sangat jelas di GPS saya 👍';
      } else if (lower.contains('baju') || lower.contains('jaket') || lower.contains('helm')) {
        reply = 'Siap kak, sudah saya catat ciri-cirinya, nanti saya klakson ya.';
      } else if (lower.contains('makasih') || lower.contains('terima kasih') || lower.contains('oke')) {
        reply = 'Sama-sama kak! Tetap hati-hati ya.';
      } else {
        reply = 'Siap kak! Mohon ditunggu sebentar ya, saya sedang di jalan.';
      }

      final now = DateTime.now();
      final timeStr =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      setState(() {
        _isDriverTyping = false;
        _messages.add(
          _ChatMessage(
            text: reply,
            isMe: false,
            time: timeStr,
          ),
        );
      });
      _scrollToBottom();
    });
  }

  void _showCallDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        width: double.infinity,
        height: MediaQuery.of(context).size.height * 0.72,
        decoration: const BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Panggilan Suara KuyGo',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 24),
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accentBlue, width: 2),
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 52),
            ),
            const SizedBox(height: 16),
            Text(
              widget.driverName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${widget.plateNumber} • ${widget.vehicleInfo}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.mic, color: AppColors.accentBlue, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'Tersambung (00:14)',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),
            // Tombol Tutup Panggilan
            GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.call_end_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person, color: Colors.white, size: 24),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primaryDark, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.driverName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '${widget.plateNumber} • ${widget.vehicleInfo}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.phone_rounded, color: AppColors.accentBlue),
            tooltip: 'Hubungi Driver',
            onPressed: _showCallDialog,
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          // ── Trip Destination Reminder Pill ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFFE3EDF7),
            child: Row(
              children: [
                const Icon(Icons.navigation_rounded, size: 16, color: AppColors.primaryDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Rute: $_routeLabel',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark.withValues(alpha: 0.9),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // ── Chat Messages List ──
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return _buildMessageBubble(msg);
              },
            ),
          ),

          // ── Typing Indicator ──
          if (_isDriverTyping)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${widget.driverName} sedang mengetik...',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: AppColors.grey500,
                    ),
                  ),
                ],
              ),
            ),

          // ── Quick Action Chips ──
          Container(
            height: 44,
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: _quickChips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final chipText = _quickChips[index];
                return ActionChip(
                  label: Text(chipText),
                  labelStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primaryDark,
                  ),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFD6E4F0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onPressed: () => _sendMessage(chipText),
                );
              },
            ),
          ),

          // ── Bottom Message Input Bar ──
          Container(
            padding: EdgeInsets.fromLTRB(
              12,
              8,
              12,
              MediaQuery.of(context).padding.bottom + 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F4F8),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _textController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _sendMessage,
                      decoration: const InputDecoration(
                        hintText: 'Ketik pesan ke driver...',
                        hintStyle: TextStyle(fontSize: 14, color: AppColors.grey400),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _sendMessage(_textController.text),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.accentBlue,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 20,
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

  Widget _buildMessageBubble(_ChatMessage msg) {
    return Align(
      alignment: msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.76,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: msg.isMe ? AppColors.accentBlue : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(msg.isMe ? 16 : 4),
            bottomRight: Radius.circular(msg.isMe ? 4 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment:
              msg.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              msg.text,
              style: TextStyle(
                fontSize: 14,
                color: msg.isMe ? Colors.white : AppColors.textPrimary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  msg.time,
                  style: TextStyle(
                    fontSize: 10,
                    color: msg.isMe
                        ? Colors.white.withValues(alpha: 0.8)
                        : AppColors.grey400,
                  ),
                ),
                if (msg.isMe) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.done_all_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
