import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../firebase_options.dart';

/// Hasil operasi autentikasi / Firebase yang aman di UI.
class AuthActionResult {
  final bool success;
  final String? uid;
  final String? errorMessage;

  const AuthActionResult({
    required this.success,
    this.uid,
    this.errorMessage,
  });
}

/// Service terpusat untuk Firebase Core, Auth, dan Cloud Firestore
/// untuk aplikasi Passenger dan Driver KuyGo.
///
/// Jika `lib/firebase_options.dart` masih memakai nilai placeholder
/// (sebelum menjalankan `flutterfire configure`), service akan berjalan
/// dalam mode offline/lokal tanpa crash.
class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  bool _isInitialized = false;
  bool _googleInitialized = false;
  bool get isInitialized => _isInitialized;

  FirebaseAuth? get auth => _isInitialized ? FirebaseAuth.instance : null;
  FirebaseFirestore? get firestore =>
      _isInitialized ? FirebaseFirestore.instance : null;

  User? get currentUser => _isInitialized ? FirebaseAuth.instance.currentUser : null;
  String? get currentUid => currentUser?.uid;

  bool _hasValidOptions(FirebaseOptions options) {
    return options.apiKey.isNotEmpty &&
        !options.apiKey.startsWith('YOUR_') &&
        options.projectId.isNotEmpty &&
        !options.projectId.startsWith('your-') &&
        options.appId.isNotEmpty &&
        !options.appId.contains('your_');
  }

  /// Inisialisasi Firebase sekali saat aplikasi startup.
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      if (Firebase.apps.isNotEmpty) {
        _isInitialized = true;
        return;
      }

      final options = DefaultFirebaseOptions.currentPlatform;
      if (!_hasValidOptions(options)) {
        debugPrint(
          '[KuyGo Firebase] Konfigurasi placeholder terdeteksi. '
          'Jalankan `flutterfire configure` atau isi lib/firebase_options.dart '
          'untuk mengaktifkan Auth, Firestore, dan Storage.',
        );
        return;
      }

      await Firebase.initializeApp(options: options);
      _isInitialized = true;
      debugPrint('[KuyGo Firebase] Terhubung ke project ${options.projectId}');
    } catch (e) {
      debugPrint('[KuyGo Firebase] Inisialisasi dilewati ($e)');
    }
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Akun tidak ditemukan. Silakan daftar terlebih dahulu.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk dengan akun tersebut.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 8 karakter).';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba beberapa saat lagi.';
      default:
        return e.message ?? 'Autentikasi gagal (${e.code}).';
    }
  }

  // ── Cek Role & Profil ──

  /// Mengembalikan `'driver'`, `'passenger'`, atau `null` jika belum terdaftar
  /// di Firestore (atau Firebase belum diinisialisasi).
  Future<String?> getAccountRole([String? uid]) async {
    final targetUid = uid ?? currentUid;
    if (!_isInitialized || targetUid == null) return null;
    try {
      final db = FirebaseFirestore.instance;
      final driverDoc = await db.collection('drivers').doc(targetUid).get();
      if (driverDoc.exists) {
        return driverDoc.data()?['role']?.toString() ?? 'driver';
      }
      final userDoc = await db.collection('users').doc(targetUid).get();
      if (userDoc.exists) {
        return userDoc.data()?['role']?.toString() ?? 'passenger';
      }
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal cek role akun: $e');
    }
    return null;
  }

  /// Mengambil data profil driver yang sedang login dari Firestore.
  Future<Map<String, dynamic>?> getDriverProfile([String? uid]) async {
    final targetUid = uid ?? currentUid;
    if (!_isInitialized || targetUid == null) return null;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(targetUid)
          .get();
      if (doc.exists) return doc.data();
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal ambil profil driver: $e');
    }
    return null;
  }

  // ── Autentikasi Passenger ──

  Future<AuthActionResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!_isInitialized) {
      return const AuthActionResult(success: true);
    }
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return AuthActionResult(success: true, uid: cred.user?.uid);
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(success: false, errorMessage: _mapAuthError(e));
    } catch (e) {
      return AuthActionResult(
        success: false,
        errorMessage: 'Gagal masuk: $e',
      );
    }
  }

  Future<AuthActionResult> registerPassenger({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (!_isInitialized) {
      return const AuthActionResult(success: true);
    }
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user?.uid;
      if (uid != null) {
        await cred.user?.updateDisplayName(name.trim());
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'uid': uid,
          'role': 'passenger',
          'name': name.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      return AuthActionResult(success: true, uid: uid);
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(success: false, errorMessage: _mapAuthError(e));
    } catch (e) {
      return AuthActionResult(
        success: false,
        errorMessage: 'Gagal mendaftar: $e',
      );
    }
  }

  // ── Autentikasi Google ──

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    const serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
    await GoogleSignIn.instance.initialize(
      serverClientId: serverClientId.isEmpty ? null : serverClientId,
    );
    _googleInitialized = true;
  }

  /// Login/registrasi dengan akun Google (email & profil dari Google).
  Future<AuthActionResult> signInWithGoogle({String role = 'driver'}) async {
    if (!_isInitialized) {
      return const AuthActionResult(success: true);
    }
    try {
      await _ensureGoogleInitialized();
      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        return const AuthActionResult(
          success: false,
          errorMessage: 'Token Google tidak tersedia. Coba lagi.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCred =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCred.user;
      if (user != null) {
        final db = FirebaseFirestore.instance;
        if (role == 'driver') {
          final existingPassenger =
              await db.collection('users').doc(user.uid).get();
          if (existingPassenger.exists &&
              (existingPassenger.data()?['role']?.toString() ?? 'passenger') ==
                  'passenger') {
            return AuthActionResult(success: true, uid: user.uid);
          }
          final driverRef = db.collection('drivers').doc(user.uid);
          final existingDriver = await driverRef.get();
          await driverRef.set({
            'uid': user.uid,
            'role': 'driver',
            'name': (user.displayName ?? googleUser.displayName ?? '').trim(),
            'email': user.email ?? googleUser.email,
            'phone': user.phoneNumber ?? '',
            'photoUrl': user.photoURL ?? googleUser.photoUrl,
            'authProvider': 'google',
            if (!existingDriver.exists) 'isOnline': false,
            if (!existingDriver.exists) 'rating': 5.0,
            'lastLoginAt': FieldValue.serverTimestamp(),
            if (!existingDriver.exists) 'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } else {
          final userRef = db.collection('users').doc(user.uid);
          final existing = await userRef.get();
          await userRef.set({
            'uid': user.uid,
            if (!existing.exists) 'role': 'passenger',
            'name': (user.displayName ?? googleUser.displayName ?? '').trim(),
            'email': user.email ?? googleUser.email,
            'phone': user.phoneNumber ?? '',
            'photoUrl': user.photoURL ?? googleUser.photoUrl,
            'authProvider': 'google',
            'lastLoginAt': FieldValue.serverTimestamp(),
            if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }
      return AuthActionResult(success: true, uid: user?.uid);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const AuthActionResult(
          success: false,
          errorMessage: 'Login Google dibatalkan.',
        );
      }
      return AuthActionResult(
        success: false,
        errorMessage:
            'Login Google gagal: ${e.description ?? e.code.name}',
      );
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(success: false, errorMessage: _mapAuthError(e));
    } catch (e) {
      return AuthActionResult(
        success: false,
        errorMessage: 'Gagal masuk dengan Google: $e',
      );
    }
  }

  // ── Autentikasi & Profil Driver ──

  Future<AuthActionResult> registerDriver({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String address,
    required int birthDay,
    required String birthMonth,
    required int birthYear,
    required String vehicleCategory,
    required String vehicleBrand,
    required String plateNumber,
    required String stnkNumber,
    required String simNumber,
    required String vehiclePhotoName,
    required String stnkPhotoName,
    required String simPhotoName,
  }) async {
    if (!_isInitialized) {
      return const AuthActionResult(success: true);
    }
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user?.uid;
      if (uid != null) {
        await cred.user?.updateDisplayName(name.trim());
        await FirebaseFirestore.instance.collection('drivers').doc(uid).set({
          'uid': uid,
          'role': 'driver',
          'name': name.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'address': address.trim(),
          'birthDate': {
            'day': birthDay,
            'month': birthMonth,
            'year': birthYear,
            'formatted': '$birthDay $birthMonth $birthYear',
          },
          'vehicle': {
            'category': vehicleCategory,
            'brand': vehicleBrand.trim(),
            'plateNumber': plateNumber.trim().toUpperCase(),
            'photoName': vehiclePhotoName,
          },
          'documents': {
            'stnkNumber': stnkNumber.trim().toUpperCase(),
            'stnkPhotoName': stnkPhotoName,
            'simNumber': simNumber.trim(),
            'simPhotoName': simPhotoName,
          },
          'isOnline': false,
          'rating': 5.0,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      return AuthActionResult(success: true, uid: uid);
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(success: false, errorMessage: _mapAuthError(e));
    } catch (e) {
      return AuthActionResult(
        success: false,
        errorMessage: 'Gagal mendaftar driver: $e',
      );
    }
  }

  Future<void> updateDriverProfile({
    required String name,
    required String bio,
    required String phone,
    required String email,
    required String address,
    required int birthDay,
    required String birthMonth,
    required int birthYear,
    required String vehicleCategory,
    required String vehicleBrand,
    required String plateNumber,
    required String stnkNumber,
    required String simNumber,
    required String vehiclePhotoName,
    required String stnkPhotoName,
    required String simPhotoName,
    String? photoBase64,
    bool removePhoto = false,
  }) async {
    final uid = currentUid;
    if (!_isInitialized || uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('drivers').doc(uid).set({
        'name': name.trim(),
        'bio': bio.trim(),
        'phone': phone.trim(),
        'email': email.trim(),
        'address': address.trim(),
        if (removePhoto) 'photoBase64': FieldValue.delete(),
        if (removePhoto) 'photoUrl': FieldValue.delete(),
        if (!removePhoto && photoBase64 != null) 'photoBase64': photoBase64,
        'birthDate': {
          'day': birthDay,
          'month': birthMonth,
          'year': birthYear,
          'formatted': '$birthDay $birthMonth $birthYear',
        },
        'vehicle': {
          'category': vehicleCategory,
          'brand': vehicleBrand.trim(),
          'plateNumber': plateNumber.trim().toUpperCase(),
          'photoName': vehiclePhotoName,
        },
        'documents': {
          'stnkNumber': stnkNumber.trim().toUpperCase(),
          'stnkPhotoName': stnkPhotoName,
          'simNumber': simNumber.trim(),
          'simPhotoName': simPhotoName,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal update profil driver: $e');
    }
  }

  Future<AuthActionResult> sendPasswordReset(String email) async {
    if (!_isInitialized) {
      return const AuthActionResult(success: true);
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      return const AuthActionResult(success: true);
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(success: false, errorMessage: _mapAuthError(e));
    } catch (e) {
      return AuthActionResult(
        success: false,
        errorMessage: 'Gagal mengirim email reset password: $e',
      );
    }
  }

  Future<void> signOut() async {
    if (!_isInitialized) return;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal signOut: $e');
    }
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (e) {
        debugPrint('[KuyGo Firebase] Gagal signOut Google: $e');
      }
    }
  }

  // ── Cloud Messaging: Token Push Notification ──

  Future<void> saveFcmToken(String token) async {
    final uid = currentUid;
    if (!_isInitialized || uid == null || token.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('fcm_tokens').doc(uid).set({
        'token': token,
        'platform': defaultTargetPlatform.name,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal simpan token FCM: $e');
    }
  }

  // ── Cloud Firestore: Chat Realtime ──

  Future<void> syncChatSession({
    required String sessionId,
    required String driverName,
    required String passengerName,
    required String vehicleInfo,
    required String plateNumber,
    required String route,
  }) async {
    if (!_isInitialized) return;
    try {
      await FirebaseFirestore.instance.collection('chats').doc(sessionId).set({
        'ownerUid': currentUid,
        'driverName': driverName,
        'passengerName': passengerName,
        'vehicleInfo': vehicleInfo,
        'plateNumber': plateNumber,
        'route': route,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal sync sesi chat: $e');
    }
  }

  Future<void> syncChatMessage({
    required String sessionId,
    required String text,
    required bool isPassenger,
    required String time,
    String? clientId,
  }) async {
    if (!_isInitialized) return;
    try {
      final chatRef =
          FirebaseFirestore.instance.collection('chats').doc(sessionId);
      await chatRef.collection('messages').add({
        'text': text,
        'senderRole': isPassenger ? 'passenger' : 'driver',
        'isMe': isPassenger,
        'time': time,
        if (clientId != null) 'clientId': clientId,
        'sentAt': Timestamp.now(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      await chatRef.set({
        'lastMessage': text,
        'lastMessageTime': time,
        'lastSenderRole': isPassenger ? 'passenger' : 'driver',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal kirim pesan Firestore: $e');
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? watchChats() {
    if (!_isInitialized) return null;
    return FirebaseFirestore.instance.collection('chats').snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? watchChatMessages(
    String sessionId,
  ) {
    if (!_isInitialized) return null;
    return FirebaseFirestore.instance
        .collection('chats')
        .doc(sessionId)
        .collection('messages')
        .snapshots();
  }

  // ── Cloud Firestore: Orders Real-Time (Passenger ↔ Driver) ──

  Future<String?> createOrder({
    required String pickupTitle,
    required String pickupAddress,
    required double pickupLat,
    required double pickupLng,
    required String destinationTitle,
    required String destinationAddress,
    required double destLat,
    required double destLng,
    required String rideType,
    required String fareText,
    required double distanceKm,
    required int durationMinutes,
    String? orderCode,
  }) async {
    final uid = currentUid;
    if (!_isInitialized || uid == null) return null;
    try {
      final ref = await FirebaseFirestore.instance.collection('orders').add({
        'orderCode': orderCode ?? 'KYG-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        'passengerUid': uid,
        'passengerName': (currentUser?.displayName ?? currentUser?.email ?? 'Penumpang').trim(),
        'passengerPhone': currentUser?.phoneNumber ?? '',
        'pickupTitle': pickupTitle,
        'pickupAddress': pickupAddress,
        'pickupLat': pickupLat,
        'pickupLng': pickupLng,
        'destinationTitle': destinationTitle,
        'destinationAddress': destinationAddress,
        'destLat': destLat,
        'destLng': destLng,
        'rideType': rideType,
        'fareText': fareText,
        'distanceKm': distanceKm,
        'durationMinutes': durationMinutes,
        'status': 'searching',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal buat order Firestore: $e');
      return null;
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>>? watchOrder(String docId) {
    if (!_isInitialized || docId.isEmpty) return null;
    return FirebaseFirestore.instance.collection('orders').doc(docId).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? watchSearchingOrders() {
    if (!_isInitialized) return null;
    return FirebaseFirestore.instance
        .collection('orders')
        .where('status', isEqualTo: 'searching')
        .snapshots();
  }

  /// Pantau order aktif milik driver ini (aturan 1 driver = 1 penumpang).
  Stream<QuerySnapshot<Map<String, dynamic>>>? watchDriverActiveOrders() {
    final uid = currentUid;
    if (!_isInitialized || uid == null || uid.isEmpty) return null;
    return FirebaseFirestore.instance
        .collection('orders')
        .where('driverUid', isEqualTo: uid)
        .where('status', whereIn: ['accepted', 'on_trip', 'arrived'])
        .snapshots();
  }

  Future<({bool ok, String message})> acceptOrderChecked({
    required String orderDocId,
    required String driverName,
    required String vehicleInfo,
    required String plateNumber,
    String driverPhone = '',
  }) async {
    final uid = currentUid;
    if (!_isInitialized || uid == null || orderDocId.isEmpty) {
      return (ok: false, message: 'Firebase atau akun driver belum siap.');
    }
    try {
      // Aturan 1 driver = 1 penumpang: tolak bila masih ada order aktif lain.
      final activeSnap = await FirebaseFirestore.instance
          .collection('orders')
          .where('driverUid', isEqualTo: uid)
          .where('status', whereIn: ['accepted', 'on_trip', 'arrived'])
          .limit(5)
          .get();

      for (final activeDoc in activeSnap.docs) {
        if (activeDoc.id != orderDocId) {
          final activePassenger =
              (activeDoc.data()['passengerName'] ?? 'penumpang lain').toString();
          return (
            ok: false,
            message:
                'Tidak dapat menerima order karena Anda masih mengantar $activePassenger (maks. 1 driver 1 penumpang).',
          );
        }
      }

      final orderRef =
          FirebaseFirestore.instance.collection('orders').doc(orderDocId);
      final accepted = await FirebaseFirestore.instance
          .runTransaction<({bool ok, String message})>((tx) async {
        final snap = await tx.get(orderRef);
        if (!snap.exists) {
          return (ok: false, message: 'Order tidak ditemukan.');
        }
        final currentStatus = (snap.data()?['status'] ?? '').toString();
        if (currentStatus != 'searching') {
          return (
            ok: false,
            message: 'Order sudah diambil driver lain atau dibatalkan.',
          );
        }
        tx.update(orderRef, {
          'status': 'accepted',
          'driverUid': uid,
          'driverName': driverName,
          'driverPhone': driverPhone,
          'vehicleInfo': vehicleInfo,
          'plateNumber': plateNumber,
          'acceptedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return (ok: true, message: 'Order berhasil diterima.');
      });

      if (accepted.ok) {
        unawaited(
          FirebaseFirestore.instance.collection('drivers').doc(uid).set({
            'role': 'driver',
            'isBusy': true,
            'activeOrderId': orderDocId,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true)),
        );
      }
      return accepted;
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal terima order: $e');
      return (ok: false, message: 'Gagal menerima order. Coba lagi.');
    }
  }

  Future<bool> acceptOrder({
    required String orderDocId,
    required String driverName,
    required String vehicleInfo,
    required String plateNumber,
    String driverPhone = '',
  }) async {
    final res = await acceptOrderChecked(
      orderDocId: orderDocId,
      driverName: driverName,
      vehicleInfo: vehicleInfo,
      plateNumber: plateNumber,
      driverPhone: driverPhone,
    );
    return res.ok;
  }

  Future<void> updateOrderStatus(String orderDocId, String status) async {
    if (!_isInitialized || orderDocId.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderDocId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final uid = currentUid;
      if (uid != null && (status == 'completed' || status == 'cancelled')) {
        await FirebaseFirestore.instance.collection('drivers').doc(uid).set({
          'role': 'driver',
          'isBusy': false,
          'activeOrderId': null,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal update status order: $e');
    }
  }

  /// Update status pembayaran pada dokumen order Firestore agar Driver & Passenger sinkron real-time.
  Future<void> updateOrderPaymentStatus({
    required String orderDocId,
    required String paymentStatus,
    String? paymentMethodId,
    String? paymentMethodName,
  }) async {
    if (!_isInitialized || orderDocId.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderDocId).update({
        'paymentStatus': paymentStatus,
        if (paymentMethodId != null && paymentMethodId.isNotEmpty)
          'paymentMethodId': paymentMethodId,
        if (paymentMethodName != null && paymentMethodName.isNotEmpty)
          'paymentMethodName': paymentMethodName,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal update status pembayaran order: $e');
    }
  }

  /// Broadcast koordinat GPS driver secara real-time ke dokumen order Firestore.
  Future<void> updateOrderLocation({
    required String orderDocId,
    required double lat,
    required double lng,
  }) async {
    if (!_isInitialized || orderDocId.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderDocId).update({
        'driverLat': lat,
        'driverLng': lng,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal update lokasi driver: $e');
    }
  }

  // ── Cloud Firestore: Pembayaran & Rating ──

  Future<void> recordPayment({
    required String paymentMethodId,
    required String paymentMethodName,
    required String totalAmount,
    String? orderId,
    String? driverUid,
  }) async {
    if (!_isInitialized) return;
    try {
      await FirebaseFirestore.instance.collection('payments').add({
        'orderId': orderId ?? 'KYG-${DateTime.now().millisecondsSinceEpoch}',
        'passengerUid': currentUid,
        if (driverUid != null && driverUid.isNotEmpty) 'driverUid': driverUid,
        'methodId': paymentMethodId,
        'methodName': paymentMethodName,
        'totalAmount': totalAmount,
        'status': 'paid',
        'paidAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal simpan pembayaran: $e');
    }
  }

  Future<bool> submitRating({
    required int rating,
    required String comment,
    String driverName = 'Ahmad Rizky',
    String? driverUid,
    String? orderId,
  }) async {
    if (!_isInitialized) return false;
    try {
      await FirebaseFirestore.instance.collection('ratings').add({
        'orderId': orderId,
        'passengerUid': currentUid,
        'passengerName': (currentUser?.displayName ?? currentUser?.email ?? 'Penumpang').trim(),
        if (driverUid != null && driverUid.isNotEmpty) 'driverUid': driverUid,
        'driverName': driverName,
        'rating': rating,
        'comment': comment.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal simpan rating: $e');
      return false;
    }
  }

  // ── URL Dokumen Driver (diunggah ke backend, disimpan di Firestore) ──

  Future<void> updateDriverDocumentUrls({
    required String driverUid,
    String? vehiclePhotoUrl,
    String? stnkPhotoUrl,
    String? simPhotoUrl,
  }) async {
    if (!_isInitialized) return;
    final vehicle = <String, dynamic>{};
    if (vehiclePhotoUrl != null) vehicle['photoUrl'] = vehiclePhotoUrl;
    final documents = <String, dynamic>{};
    if (stnkPhotoUrl != null) documents['stnkPhotoUrl'] = stnkPhotoUrl;
    if (simPhotoUrl != null) documents['simPhotoUrl'] = simPhotoUrl;
    final data = <String, dynamic>{};
    if (vehicle.isNotEmpty) data['vehicle'] = vehicle;
    if (documents.isNotEmpty) data['documents'] = documents;
    if (data.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(driverUid)
          .set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[KuyGo Firebase] Gagal simpan URL dokumen driver: $e');
    }
  }
}
