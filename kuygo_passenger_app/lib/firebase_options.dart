import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Konfigurasi default Firebase untuk aplikasi KuyGo.
/// Ganti nilai placeholder di bawah dengan konfigurasi dari Firebase Console,
/// atau jalankan `flutterfire configure` untuk menimpa file ini secara otomatis.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions belum dikonfigurasi untuk Linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions tidak mendukung platform ini.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'YOUR_WEB_API_KEY',
    appId: '1:000000000000:web:your_web_app_id',
    messagingSenderId: '000000000000',
    projectId: 'your-kuygo-project-id',
    authDomain: 'your-kuygo-project-id.firebaseapp.com',
    storageBucket: 'your-kuygo-project-id.firebasestorage.app',
  );

  static const String _flavor = String.fromEnvironment('FLUTTER_APP_FLAVOR');

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB8rsSGHKIToUHNq6gwiyv0-8nHAL07ifs',
    appId: _flavor == 'driver'
        ? '1:965820233266:android:e4ad1bcc0d53aead00ae2b'
        : '1:965820233266:android:4028ab8e94e3ab1400ae2b',
    messagingSenderId: '965820233266',
    projectId: 'kuy-go-project',
    storageBucket: 'kuy-go-project.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: '1:000000000000:ios:your_ios_app_id',
    messagingSenderId: '000000000000',
    projectId: 'your-kuygo-project-id',
    storageBucket: 'your-kuygo-project-id.firebasestorage.app',
    iosBundleId: 'com.kuygo.kuygoPassenger',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'YOUR_MACOS_API_KEY',
    appId: '1:000000000000:ios:your_macos_app_id',
    messagingSenderId: '000000000000',
    projectId: 'your-kuygo-project-id',
    storageBucket: 'your-kuygo-project-id.firebasestorage.app',
    iosBundleId: 'com.kuygo.kuygoPassenger',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'YOUR_WINDOWS_API_KEY',
    appId: '1:000000000000:web:your_windows_app_id',
    messagingSenderId: '000000000000',
    projectId: 'your-kuygo-project-id',
    authDomain: 'your-kuygo-project-id.firebaseapp.com',
    storageBucket: 'your-kuygo-project-id.firebasestorage.app',
  );
}
