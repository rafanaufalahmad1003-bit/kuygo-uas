// ── Entry point khusus DRIVER saja ──
// Jalankan file ini untuk buka app Driver (flavor/package id driver)
import 'dart:async';

import 'package:flutter/material.dart';
import 'core/services/firebase_service.dart';
import 'core/services/notification_service.dart';
import 'driver/driver_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.instance.init();
  // Jangan blokir first frame bila layanan FCM/Play Services lambat merespons.
  unawaited(NotificationService.instance.init(role: 'driver'));
  runDriverApp();
}
