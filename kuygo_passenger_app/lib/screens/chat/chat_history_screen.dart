import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/chat_history_store.dart';
import '../../core/services/firebase_service.dart';
import '../../core/widgets/curved_navy_header.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// ChatHistoryScreen – Daftar Riwayat Chat Penumpang ↔ Driver
/// Terhubung real-time ke Cloud Firestore (`chats`), fallback lokal bila offline.
/// ─────────────────────────────────────────────────────────────────────────────
class ChatHistoryScreen extends StatefulWidget {
  const ChatHistoryScreen({super.key});

  @override
  State<ChatHistoryScreen> createState() => _ChatHistoryScreenState();
}

class _ChatHistoryScreenState extends State<ChatHistoryScreen> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatsSub;
  bool _live = false;
  List<ChatSession> _remote = [];

  @override
  void initState() {
    super.initState();
    final fb = FirebaseService.instance;
    if (fb.isInitialized && fb.currentUid != null) {
      _live = true;
      _chatsSub = fb.watchChats()?.listen(
        _onChats,
        onError: (Object e) {
          debugPrint('[KuyGo Passenger Chat] Listener gagal: $e');
          if (!mounted) return;
          setState(() {
            _live = false;
            ChatHistoryStore.instance.ensureSampleData();
          });
        },
      );
    } else {
      ChatHistoryStore.instance.ensureSampleData();
    }
  }

  @override
  void dispose() {
    _chatsSub?.cancel();
    super.dispose();
  }

  int _docMillis(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    for (final key in ['updatedAt', 'createdAt']) {
      final v = data?[key];
      if (v is Timestamp) return v.millisecondsSinceEpoch;
      if (v is DateTime) return v.millisecondsSinceEpoch;
    }
    return 0;
  }

  void _onChats(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final docs = snapshot.docs.toList()
      ..sort((a, b) => _docMillis(b).compareTo(_docMillis(a)));
    final list = <ChatSession>[];
    for (final doc in docs) {
      final d = doc.data();
      final lastMsg = (d['lastMessage'] ?? '').toString();
      final lastRole = (d['lastSenderRole'] ?? 'passenger').toString();
      final lastTime = (d['lastMessageTime'] ?? '').toString();
      final updated = d['updatedAt'];
      final createdAt = updated is Timestamp
          ? updated.toDate()
          : (updated is DateTime ? updated : DateTime.now());
      list.add(ChatSession(
        id: doc.id,
        driverName: (d['driverName'] ?? 'Driver KuyGo').toString(),
        passengerName: (d['passengerName'] ?? 'Penumpang').toString(),
        vehicleInfo: (d['vehicleInfo'] ?? 'Honda Vario 150').toString(),
        plateNumber: (d['plateNumber'] ?? 'BL 4567 KY').toString(),
        route: (d['route'] ?? 'Rute KuyGo').toString(),
        createdAt: createdAt,
        messages: lastMsg.isEmpty
            ? []
            : [
                ChatMessage(
                  text: lastMsg,
                  isMe: lastRole == 'passenger',
                  time: lastTime,
                ),
              ],
      ));
    }
    if (!mounted) return;
    setState(() => _remote = list);
  }

  @override
  Widget build(BuildContext context) {
    final sessions = _live ? _remote : ChatHistoryStore.instance.sessions;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const CurvedNavyHeader(
            title: 'Riwayat Chat',
            showBackButton: false,
            bottomPadding: 20,
          ),
          Expanded(
            child: sessions.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    itemCount: sessions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return _buildChatCard(sessions[index]);
                    },
                  ),
          ),
        ],
      ),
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
          currentIndex: 1,
          onTap: (index) {
            if (index == 0) {
              Navigator.pushReplacementNamed(context, AppConstants.homeRoute);
            } else if (index == 2) {
              Navigator.pushReplacementNamed(
                  context, AppConstants.tripHistoryRoute);
            } else if (index == 3) {
              Navigator.pushReplacementNamed(
                  context, AppConstants.profileRoute);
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primaryDark.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 40,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Belum Ada Chat',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Riwayat chat dengan driver\nakan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatCard(ChatSession session) {
    final timeAgo = _formatTimeAgo(session.createdAt);
    final unread = session.unreadCount;

    return GestureDetector(
      onTap: () async {
        await Navigator.pushNamed(
          context,
          AppConstants.chatRoute,
          arguments: {
            'sessionId': session.id,
            'driverName': session.driverName,
            'vehicleInfo': session.vehicleInfo,
            'plateNumber': session.plateNumber,
            'routeLabel': session.route,
          },
        );
        if (mounted) {
          setState(() {});
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: unread > 0
                ? AppColors.accentBlue.withValues(alpha: 0.3)
                : AppColors.grey200,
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
          children: [
            Stack(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person, color: Colors.white, size: 30),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: AppColors.grey400,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white, width: 2),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          session.driverName,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight:
                                unread > 0 ? FontWeight.w800 : FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        timeAgo,
                        style: TextStyle(
                          fontSize: 11,
                          color: unread > 0
                              ? AppColors.accentBlue
                              : AppColors.textSecondary,
                          fontWeight:
                              unread > 0 ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.navigation_rounded,
                          size: 12, color: AppColors.accentBlue),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          session.route,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.accentBlue,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          session.lastMessagePreview,
                          style: TextStyle(
                            fontSize: 13,
                            color: unread > 0
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                            fontWeight:
                                unread > 0 ? FontWeight.w500 : FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (unread > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: const BoxDecoration(
                            color: AppColors.accentBlue,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$unread',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
}
