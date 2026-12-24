# 📖 Panduan Lengkap Menjalankan KuyGo App

> Aplikasi ride-hailing **KuyGo** untuk Universitas Malikussaleh, Lhokseumawe, Aceh
> Dibuat dengan **Flutter** — bisa jalan di Chrome, Android, iOS, Windows

---

## 📋 DAFTAR ISI

1. [Untuk Kamu (Pemilik Project)](#-untuk-kamu-pemilik-project)
2. [Untuk Kawan (Yang Menerima ZIP)](#-untuk-kawan-yang-menerima-zip)
3. [Cara Jalankan di Chrome](#-cara-1-jalankan-di-chrome-paling-gampang)
4. [Cara Jalankan di HP Android](#-cara-2-jalankan-di-hp-android)
5. [Cara Jalankan di VS Code](#-cara-3-jalankan-di-vs-code)
6. [Pilih Mode: Passenger atau Driver](#-pilih-mode-passenger-atau-driver)
7. [Troubleshooting / Masalah Umum](#-troubleshooting--masalah-umum)

---

## 👤 Untuk Kamu (Pemilik Project)

Kamu sudah punya project-nya di laptop. Tinggal jalankan!

### Lokasi folder project:
```
C:\Users\USER\Downloads\KuyGo Passenger\kuygo_passenger_app
```

### Cara cepat:
| Mau apa? | Klik file ini di Downloads |
|----------|---------------------------|
| Jalankan **Passenger** di Chrome | `JALANKAN_KUYGO_PASSENGER.bat` |
| Jalankan **Driver** di Chrome | `JALANKAN_KUYGO_DRIVER.bat` |
| Buka di **VS Code** | `BUKA_DI_VSCODE.bat` (di Desktop) |

---

## 🤝 Untuk Kawan (Yang Menerima ZIP)

### Langkah 1: Install Flutter

> [!IMPORTANT]
> Flutter **WAJIB** diinstall dulu sebelum bisa menjalankan app

1. Buka: **https://docs.flutter.dev/get-started/install**
2. Pilih sistem operasi kawan (Windows / Mac / Linux)
3. Download Flutter SDK
4. Extract ke lokasi yang mudah, contoh:
   - Windows: `C:\flutter`
   - Mac/Linux: `~/flutter`
5. **Tambahkan ke PATH:**
   - **Windows:** Buka System Environment Variables → Path → Tambah `C:\flutter\bin`
   - **Mac/Linux:** Tambah di `~/.bashrc` atau `~/.zshrc`:
     ```bash
     export PATH="$HOME/flutter/bin:$PATH"
     ```
6. Buka terminal/CMD baru, ketik:
   ```bash
   flutter doctor
   ```
   Pastikan ada ✅ di **Flutter** dan **Chrome** (minimal)

### Langkah 2: Install Google Chrome
- Download di: **https://www.google.com/chrome/**
- Chrome dipakai untuk menjalankan app di browser

### Langkah 3: Extract ZIP
1. Cari file `KuyGo_Passenger_App.zip` yang diterima
2. **Klik kanan** → **Extract All** / **Extract Here**
3. Akan muncul folder: `kuygo_passenger_app`

### Langkah 4: Buka Terminal di Folder Project
- **Windows:** Buka folder `kuygo_passenger_app` → klik di address bar → ketik `cmd` → Enter
- **Mac/Linux:** Buka Terminal → `cd` ke folder project
  ```bash
  cd /path/to/kuygo_passenger_app
  ```

### Langkah 5: Download Library (Wajib, Cuma Sekali)
```bash
flutter pub get
```
> Tunggu sampai selesai. Ini download semua library yang dibutuhkan app.
> Butuh **koneksi internet**!

### Langkah 6: Jalankan!
```bash
# Jalankan PASSENGER (Penumpang)
flutter run -d chrome

# ATAU jalankan DRIVER
flutter run -d chrome -t lib/main_driver.dart
```

> [!NOTE]
> Chrome akan terbuka otomatis dan menampilkan app KuyGo! 🎉

---

## 🌐 Cara 1: Jalankan di Chrome (Paling Gampang)

### Pakai Terminal / CMD:
```bash
# 1. Buka terminal, masuk ke folder project
cd "C:\Users\USER\Downloads\KuyGo Passenger\kuygo_passenger_app"

# 2. Jalankan Passenger
flutter run -d chrome

# ATAU jalankan Driver
flutter run -d chrome -t lib/main_driver.dart
```

### Tampilan di Chrome:
- App akan terbuka di tab baru
- Tekan **F12** untuk buka DevTools (lihat ukuran HP)
- Klik icon 📱 di DevTools untuk mode **responsive/mobile view**
- Pilih device "iPhone 12 Pro" atau "Pixel 5" supaya mirip tampilan HP

### Cara Stop:
- Di terminal, tekan **`q`** untuk quit
- Atau tutup tab Chrome

### Hot Reload (Edit Langsung):
- Tekan **`r`** di terminal → app langsung update tanpa restart
- Tekan **`R`** (huruf besar) → full restart

---

## 📱 Cara 2: Jalankan di HP Android

### Syarat:
- HP Android dengan **USB Debugging** aktif
- Kabel USB

### Aktifkan USB Debugging di HP:
1. Buka **Settings** → **About Phone**
2. Ketuk **Build Number** 7 kali → muncul "Developer Mode enabled"
3. Kembali ke **Settings** → **Developer Options**
4. Aktifkan **USB Debugging** ✅

### Jalankan:
```bash
# 1. Colok HP ke laptop pakai kabel USB
# 2. Di HP, tap "Allow USB Debugging" jika muncul popup

# 3. Cek HP terdeteksi
flutter devices

# 4. Jalankan Passenger
flutter run --flavor passenger

# 5. ATAU jalankan Driver
flutter run --flavor driver -t lib/main_driver.dart
```

### Build APK (untuk install tanpa laptop):
```bash
# Build APK Passenger
flutter build apk --release --flavor passenger

# Build APK Driver
flutter build apk --release --flavor driver -t lib/main_driver.dart
```
Hasil APK di: `build/app/outputs/flutter-apk/` (`app-passenger-release.apk` dan `app-driver-release.apk`). Kedua APK punya package id berbeda sehingga bisa terpasang berdampingan di satu HP (`com.kuygo.kuygo_passenger` dan `com.kuygo.kuygo_driver`).

---

## 💻 Cara 3: Jalankan di VS Code

### Langkah:

1. **Buka VS Code**
   - Klik `BUKA_DI_VSCODE.bat` di Desktop
   - Atau buka VS Code → File → Open Folder → pilih `kuygo_passenger_app`

2. **Install Extension Flutter** (sekali saja)
   - Klik icon Extensions (kotak-kotak) di sidebar kiri
   - Cari **"Flutter"** → Install
   - Cari **"Dart"** → Install

3. **Pilih Mode yang Mau Dijalankan**
   - Tekan **Ctrl + Shift + D** (buka panel Debug)
   - Di dropdown atas, pilih:
   
   | Pilihan | Fungsi |
   |---------|--------|
   | 🚶 Passenger (Chrome) | App penumpang di browser |
   | 🏍️ Driver (Chrome) | App driver di browser |
   | 🚶 Passenger (Android) | App penumpang di HP |
   | 🏍️ Driver (Android) | App driver di HP |

4. **Tekan F5** atau klik tombol ▶️ hijau

5. **Hot Reload:** Tekan **Ctrl + S** (save) → app langsung update!

---

## 🔀 Pilih Mode: Passenger atau Driver

| | Passenger (Penumpang) | Driver |
|---|---|---|
| **File utama** | `lib/main.dart` | `lib/main_driver.dart` |
| **Command Chrome** | `flutter run -d chrome` | `flutter run -d chrome -t lib/main_driver.dart` |
| **Command Android** | `flutter run --flavor passenger` | `flutter run --flavor driver -t lib/main_driver.dart` |
| **Package Android** | `com.kuygo.kuygo_passenger` | `com.kuygo.kuygo_driver` |
| **BAT file** | `JALANKAN_KUYGO_PASSENGER.bat` | `JALANKAN_KUYGO_DRIVER.bat` |
| **VS Code** | 🚶 Passenger (Chrome) | 🏍️ Driver (Chrome) |
| **Jumlah halaman** | 18 halaman | 6 halaman |

> Catatan: flavor `driver` memakai `android/app/src/driver/google-services.json` (app resmi `com.kuygo.kuygo_driver`, App ID `1:965820233266:android:e4ad1bcc0d53aead00ae2b`) dan `firebase_options.dart` otomatis memilih App ID sesuai flavor. Fingerprint SHA-1 debug keystore laptop ini sudah terdaftar untuk Google Sign-In kedua app; kalau build di laptop lain, tambahkan SHA-1 debug keystore laptop tersebut di Firebase Console (Project settings → Android app → Add fingerprint).

### Fitur Passenger:
- Splash animasi → Welcome → Login/Register
- Beranda dengan Peta OpenStreetMap
- **GPS perangkat nyata** (`geolocator` + `geocoding`): minta izin lokasi, wajibkan GPS aktif saat mulai pesan (prompt "Aktifkan Lokasi"), fallback ke lokasi default UNIMAL bila GPS mati/ditolak
- Pesan ojek: Cari lokasi → Pilih kendaraan → Cari driver → Tracking → Selesai → Rating
- Chat real-time dengan driver via Firestore (`chats/{sessionId}/messages`); bila Firebase offline otomatis memakai simulasi balasan lokal
- Push notification FCM (`firebase_messaging` + notifikasi lokal); token perangkat juga didaftarkan ke backend (`POST /api/device-tokens`)
- Riwayat perjalanan
- Profil, Pengaturan, Metode Pembayaran

### Fitur Driver:
- Splash → Login (email/password atau **Masuk dengan Google**)
- Registrasi driver dengan data kendaraan + foto kendaraan, STNK, SIM; foto diunggah ke backend Laravel (`POST /api/driver-documents`) dan tampil sebagai link di dashboard admin
- Toggle Online/Offline — **hanya bisa Online jika GPS aktif & izin lokasi diberikan**, koordinat driver dikirim ke backend (`latitude`, `longitude`)
- Terima/Tolak orderan
- Navigasi ke penumpang dengan peta
- Chat real-time dengan penumpang via Firestore (daftar chat & room mendengarkan koleksi `chats` secara langsung)
- Lihat pendapatan

---

## 🔧 Troubleshooting / Masalah Umum

### ❌ "flutter: command not found"
```
→ Flutter belum diinstall atau belum ditambahkan ke PATH
→ Lihat Langkah 1 di bagian "Untuk Kawan"
```

### ❌ "No supported devices found"
```bash
→ Chrome belum terinstall, atau coba:
flutter doctor
flutter devices
```

### ❌ Error saat `flutter pub get`
```bash
→ Pastikan koneksi internet aktif
→ Coba lagi:
flutter clean
flutter pub get
```

### ❌ Layar putih / blank di Chrome
```bash
→ Tekan Ctrl+Shift+R di Chrome (hard refresh)
→ Atau di terminal tekan R (restart)
```

### ❌ "Gradle build failed" saat build APK
```bash
→ Pastikan Java JDK terinstall
→ Download: https://adoptium.net/
→ Coba:
cd android
./gradlew clean
cd ..
flutter build apk --release --flavor passenger
```

### ❌ HP Android tidak terdeteksi
```
→ Pastikan USB Debugging aktif
→ Ganti kabel USB (pakai yang bisa transfer data, bukan charging only)
→ Di HP, pilih "File Transfer" mode saat colok USB
```

---

## ⌨️ Shortcut Penting

| Shortcut | Fungsi |
|----------|--------|
| `r` | Hot reload (update cepat) |
| `R` | Full restart |
| `q` | Quit / stop app |
| `d` | Detach (app tetap jalan, terminal lepas) |
| `h` | Tampilkan semua shortcut |
| `Ctrl + S` (VS Code) | Auto hot reload |
| `F5` (VS Code) | Start debugging |
| `Shift + F5` (VS Code) | Stop debugging |

---

> [!TIP]
> **Tips:** Kalau mau edit tampilan, semua kode ada di folder `lib/screens/`. Setelah edit, tekan **Ctrl+S** di VS Code dan app langsung update tanpa restart! 🚀

