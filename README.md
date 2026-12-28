# KuyGo — Aplikasi Ride-Hailing (UAS)

Project UAS Pemrograman Web / Mobile: aplikasi **KuyGo Passenger** dan **KuyGo Driver** (Flutter) dalam **2 folder terpisah**, dengan backend **Laravel 10 + MySQL/MariaDB** (hosting online di **Railway**), terhubung penuh ke **Firebase**, dan **Admin Dashboard Web**.

---

## Live Backend & Admin Dashboard (Railway)

Backend Laravel + MySQL sudah aktif online di Railway — **tidak perlu install XAMPP / MySQL / `.env` lokal** untuk menjalankan aplikasi HP:

- **URL Backend:** `https://kuygo-backend-production.up.railway.app`
- **Base API (sudah diset default di kedua aplikasi Flutter):** `https://kuygo-backend-production.up.railway.app/api`
- **Admin Dashboard Web:** `https://kuygo-backend-production.up.railway.app/admin`
  - **Email:** `admin@kuygo.id`
  - **Password:** `admin12345`

> Catatan: Railway dapat menidurkan layanan saat idle; request pertama mungkin sedikit lambat beberapa detik.

---

## Apa Saja yang Sudah Di-Setup?

### 1. Dua Aplikasi Flutter Standalone (Bisa Terinstall Bersamaan di 1 HP)
| Aplikasi | Folder | Package ID | Nama di HP |
|---|---|---|---|
| **Passenger** | `kuygo_passenger_app/` | `com.kuygo.kuygo_passenger` | **KuyGo** |
| **Driver** | `kuygo_driver_app/` | `com.kuygo.kuygo_driver` | **KuyGo Driver** |

### 2. Firebase (`kuy-go-project`) — Sudah Terhubung di Kedua Folder
- **Firebase Authentication:** Login & Register Email/Password, Google Sign-In, Reset Password, Auto-Login di Splash Screen, dan **proteksi role** (akun Driver dan Passenger terpisah).
- **Cloud Firestore (Real-Time):**
  - `users` — profil penumpang (+ foto profil terkompresi Base64 dari galeri/kamera)
  - `drivers` — profil driver, data kendaraan, dokumen STNK/SIM (+ foto profil dari galeri/kamera)
  - `orders` — pesanan real-time (Passenger → Driver Online → `accepted` → `on_trip` → `completed` + koordinat GPS `driverLat`/`driverLng`)
  - `chats` & `chats/{id}/messages` — chat real-time dua arah lintas 2 HP (`order_<orderDocId>`)
  - `payments` — riwayat transaksi lunas (`passengerUid` & `driverUid`) untuk menghitung pendapatan Driver otomatis
  - `ratings` — rating bintang & komentar asli dari Passenger ke Driver
  - `fcm_tokens` — token push notification per perangkat
- **Firebase Cloud Messaging (FCM):** notifikasi foreground & background (`service-account.json` sudah dipasang di **Railway Variables**).
- **Catatan:** Firebase Storage tidak dipakai (membutuhkan paket Blaze); foto profil disimpan sebagai Base64 terkompresi di Firestore dan dokumen kendaraan driver diunggah ke backend Laravel.

### 3. Integrasi API & Pihak Ketiga
| Fitur | Teknologi / API | Status |
|---|---|---|
| **Peta & Lokasi** | OpenStreetMap (`flutter_map`) + GPS (`geolocator`) | Aktif, gratis tanpa API Key |
| **Rute Jalan Asli & ETA** | **OSRM** (`router.project-osrm.org`) | Aktif, gratis tanpa API Key |
| **Pencarian Lokasi Lengkap** | **Photon API** + Nominatim + Backend Google Maps fallback | Aktif, gratis tanpa API Key |
| **Tarif Dinamis (ala Gojek)** | Dihitung dari jarak jalan asli OSRM (Motor, Hemat, Mobil, XL) | Aktif otomatis |
| **Pembayaran Digital** | **Midtrans Snap Sandbox** (QRIS, GoPay, DANA, Transfer Bank / VA) + Tunai | Key di Railway Variables |
| **KuyGo Kirim (Ekspedisi)** | **RajaOngkir / Komerce** (JNE, J&T, SiCepat, AnterAja, POS) + pilih lokasi & gerai di peta | Key di Railway Variables (otomatis simulasi bila kosong) |
| **Database Relasional & Admin** | Laravel 10 + MySQL di Railway (`/admin`) | Aktif online |

### 4. Fitur UI/UX & Pengaturan
- **Splash Screen animasi Figma** (logo K + pin, gelombang biru S-wave, siluet kota, kurir bergerak, teks `KuyGo Passenger` / `KuyGo Driver`).
- **Ikon launcher APK premium** berbeda antara Passenger dan Driver.
- **Beranda Passenger:** swipe kartu **KuyGo Motor ↔ KuyGo Mobil**, **KuyGo Kirim**, peta live, riwayat perjalanan (MySQL), riwayat chat real-time, foto profil galeri/kamera, **Mode Gelap (Dark Mode)**, **Bahasa (ID / EN)**, **Pusat Bantuan CS**, **FAQ**, **Syarat & Ketentuan**, dan **Kebijakan Privasi**.
- **Beranda Driver:** mini peta live GPS, kartu kendaraan & rating/ulasan asli, target harian progress bar, pull-to-refresh, kartu Offline modern, daftar **Order Masuk real-time** (termasuk **KuyGo Kirim**), broadcast GPS setiap 5 detik saat perjalanan, **Pendapatan** & **Riwayat Order** dari Firestore, serta **Foto Profil** galeri/kamera.

---

## Struktur Folder

```
KuyGo_Passenger_App/
├── kuygo_backend/          # Laravel 10: REST API (/api) + Admin Dashboard (/admin)
├── kuygo_passenger_app/    # Flutter khusus Passenger (com.kuygo.kuygo_passenger)
└── kuygo_driver_app/       # Flutter khusus Driver (com.kuygo.kuygo_driver)
```

---

## Tutorial Menjalankan di Laptop Lain (Teman Kelompok)

### Kebutuhan
- Flutter SDK (Dart >= 3.13)
- VS Code / Android Studio + kabel USB data (USB Debugging aktif di HP Android)
- Git

### Langkah 1 — Clone (atau Pull Update) dari GitHub
```powershell
git clone https://github.com/rafanaufalahmad1003-bit/kuygo-uas.git
cd kuygo-uas
```
*(Jika sudah pernah clone sebelumnya, cukup jalankan `git pull origin main`.)*

### Langkah 2 — Khusus Tombol "Masuk dengan Google" (Cukup 1×)
- Login **Email & Password** **langsung jalan** tanpa setting apa pun.
- Jika ingin memakai tombol **"Masuk dengan Google"** saat build dari `flutter run` di laptop lain:
  1. Minta file **`debug.keystore`** dari pemilik repo (lewat WhatsApp / Google Drive — *jangan di-upload ke GitHub publik*).
  2. Taruh file tersebut di folder: **`%USERPROFILE%\.android\debug.keystore`** di laptop masing-masing.
  - *(Alternatif: ambil SHA-1 laptop masing-masing dan minta pemilik Firebase menambahkannya di Firebase Console → `kuy-go-project` → Project Settings → Add fingerprint.)*

### Langkah 3 — Jalankan Aplikasi di HP
Tidak perlu menambahkan `--dart-define=...` karena URL backend Railway & Firebase sudah terhubung otomatis secara default.

**Jalankan KuyGo Passenger:**
```powershell
cd kuygo_passenger_app
flutter pub get
flutter run
```

**Jalankan KuyGo Driver** *(buka terminal baru)*:
```powershell
cd kuygo_driver_app
flutter pub get
flutter run
```

> **Catatan HP Android:**
> - Aktifkan **Opsi Pengembang → Debugging USB** (di OPPO/Realme/Tecno aktifkan juga *Nonaktifkan pemantauan izin* / *Instal lewat USB*).
> - Saat aplikasi pertama kali dibuka, izinkan **Lokasi (GPS)**, **Notifikasi**, dan **Kamera/Galeri**.
> - Jika gagal install karena bentrok versi lama di HP, jalankan:
>   `adb uninstall com.kuygo.kuygo_passenger` atau `adb uninstall com.kuygo.kuygo_driver`.

### Langkah 4 — Build File `.apk` Release (Opsional)
```powershell
# APK Passenger
cd kuygo_passenger_app
flutter build apk --release
# Hasil: kuygo_passenger_app/build/app/outputs/flutter-apk/app-release.apk

# APK Driver
cd ../kuygo_driver_app
flutter build apk --release
# Hasil: kuygo_driver_app/build/app/outputs/flutter-apk/app-release.apk
```
File `.apk` hasil build bisa langsung dikirim ke HP mana saja (via WhatsApp / USB) dan **langsung jalan 100% termasuk Google Sign-In**.

---

## Cara Tes Alur Real-Time Antar 2 HP
1. **HP 1 (Driver):** buka **KuyGo Driver** → login akun Driver → aktifkan switch **Online**.
2. **HP 2 (Passenger):** buka **KuyGo** → login akun Passenger → pilih lokasi & kendaraan (atau **KuyGo Kirim**) → tekan **Pesan**.
3. Di **HP Driver**, kartu **Order Masuk** akan muncul otomatis → tekan **Terima Order**.
4. HP **Passenger** otomatis pindah ke **Driver Ditemukan** (dengan nama, kendaraan, plat, dan rating asli Driver).
5. Coba tombol **Chat** di kedua HP → pesan terkirim real-time dua arah.
6. Driver tekan **Mulai perjalanan** → GPS dikirim berkala → **Sampai di tujuan** → **Konfirmasi & Selesaikan Perjalanan**.
7. Passenger menyelesaikan pembayaran (**QRIS / GoPay / DANA / Transfer Bank / Tunai**) → beri **Rating & Komentar** → rating otomatis tampil di Beranda Driver, dan order tercatat di **Admin Dashboard Railway**.

---

## Menjalankan Backend Lokal (Opsional)
Jika suatu saat ingin menjalankan Laravel secara lokal (bukan Railway):

```powershell
cd kuygo_backend
composer install
cp .env.example .env
php artisan key:generate
# Sesuaikan DB_DATABASE, DB_USERNAME, DB_PASSWORD di .env
php artisan migrate:fresh --seed
php artisan storage:link
php artisan serve --host=0.0.0.0 --port=8000
```
Lalu jalankan Flutter dengan flag override:
```powershell
flutter run --dart-define=API_BASE_URL=http://<IP-LAN-PC>:8000/api --dart-define=API_KEY=kuygo-dev-token-2026
```

---

## File yang Tidak Di-Commit ke GitHub
- `kuygo_backend/.env`
- `kuygo_backend/storage/app/firebase/service-account.json`
- `debug.keystore` (dikirim privat lewat WhatsApp/Drive kelompok)
- `kuygo_backend/vendor/`, `build/`, `.dart_tool/`
