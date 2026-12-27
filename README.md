# KuyGo — Aplikasi Ride-Hailing (UAS)

Project UAS Pemrograman Web / Mobile: aplikasi **KuyGo Passenger** dan **KuyGo Driver** (Flutter) dengan backend **Laravel 10 + MySQL/MariaDB**, terhubung ke **Firebase**, dan **Admin Dashboard web**.

## Live demo (Railway)

Backend Laravel + MySQL sudah di-host di Railway: **https://kuygo-backend-production.up.railway.app**

- API: `https://kuygo-backend-production.up.railway.app/api` (header `X-API-KEY: kuygo-dev-token-2026`)
- Admin dashboard: **https://kuygo-backend-production.up.railway.app/admin** — login `admin@kuygo.id` / `admin12345`
- APK di halaman release `v1.0.0` sudah di-build dengan URL Railway ini, jadi teman cukup install APK di HP/emulator untuk mencoba aplikasi tanpa setup backend lokal.
- Backend dibangun dari `kuygo_backend/Dockerfile` (Apache + PHP 8.1 + `pdo_mysql`), database memakai service MySQL Railway, dan variabel (APP_KEY, kredensial Midtrans sandbox, service account FCM) diisi lewat Railway Variables — tidak ada di repo.
- Catatan: Railway trial dapat menidurkan layanan saat idle; request pertama bisa lambat beberapa detik.

## Pemenuhan Syarat UAS

| Syarat | Implementasi |
|---|---|
| 1. Hubungkan ke Firebase | Firebase Auth (email/password + Google Sign-In), Cloud Firestore (chat real-time penumpang ↔ driver, data user/driver), Firebase Cloud Messaging (push notification) |
| 2. Hubungkan ke database MySQL | Backend Laravel memakai MariaDB/MySQL lewat Eloquent (`passengers`, `drivers`, `orders`, `payments`, `device_tokens`) |
| 3. Admin dashboard via web | Laravel Blade di `/admin` (login admin): Dashboard statistik, Penumpang, Driver (+ GPS & link dokumen), Order (ubah status), Pembayaran |
| 4. Integrasi pihak ketiga | Midtrans Snap (pembayaran otomatis), RajaOngkir/Komerce (ekspedisi), Google Maps (geocoding & directions, fallback OpenStreetMap), FCM HTTP v1 |

## Struktur Folder

```
KuyGo_Passenger_App/
├── kuygo_backend/          # Laravel 10: REST API (/api) + Admin Dashboard (/admin)
├── kuygo_passenger_app/    # Flutter khusus Passenger (com.kuygo.kuygo_passenger)
└── kuygo_driver_app/       # Flutter khusus Driver (com.kuygo.kuygo_driver)
```

## Menjalankan Backend

Kebutuhan: PHP >= 8.1 (XAMPP), MariaDB/MySQL, Composer.

```bash
cd kuygo_backend
composer install
cp .env.example .env
php artisan key:generate
```

Edit `.env`: `DB_DATABASE=kuygo`, `DB_USERNAME=root`, `DB_PASSWORD=` (sesuaikan). Buat database `kuygo`, lalu:

```bash
php artisan migrate:fresh --seed
php artisan storage:link
php artisan serve --host=127.0.0.1 --port=8000
```

- Admin dashboard: `http://127.0.0.1:8000/admin` — login `admin@kuygo.id` / `admin12345`.
- API: `http://127.0.0.1:8000/api` dengan header `X-API-KEY: kuygo-dev-token-2026`.
- Detail endpoint, integrasi pihak ketiga, dan konfigurasi FCM: lihat [`kuygo_backend/README.md`](kuygo_backend/README.md).

## Menjalankan Aplikasi Flutter

Kebutuhan: Flutter SDK (Dart >= 3.13), Chrome atau Android.

```bash
# Aplikasi Passenger
cd kuygo_passenger_app
flutter pub get
flutter run

# Aplikasi Driver (terminal lain)
cd kuygo_driver_app
flutter pub get
flutter run
```

Build APK release:

```bash
cd kuygo_passenger_app
flutter build apk --release
# Hasil: kuygo_passenger_app/build/app/outputs/flutter-apk/app-release.apk

cd ../kuygo_driver_app
flutter build apk --release
# Hasil: kuygo_driver_app/build/app/outputs/flutter-apk/app-release.apk
```

HP fisik (satu Wi-Fi dengan PC): jalankan backend dengan `--host=0.0.0.0`, lalu:

```bash
flutter run \
  --dart-define=API_BASE_URL=http://<IP-LAN-PC>:8000/api \
  --dart-define=API_KEY=kuygo-dev-token-2026
```

## Konfigurasi Firebase

- Masing-masing folder aplikasi sudah langsung terhubung ke project Firebase `kuy-go-project`:
  - `kuygo_passenger_app/android/app/google-services.json` (`com.kuygo.kuygo_passenger`)
  - `kuygo_driver_app/android/app/google-services.json` (`com.kuygo.kuygo_driver`)
  - Masing-masing folder juga memiliki `lib/firebase_options.dart`, `firebase.json`, `.firebaserc`, `firestore.rules`, dan `storage.rules`.
- Aturan Firestore ada di `kuygo_passenger_app/firestore.rules` (sudah di-deploy): chat dapat dibaca/ditulis semua user yang login.
- Firebase Storage tidak dipakai (butuh paket Blaze); foto dokumen driver diunggah ke backend Laravel.
- Google Sign-In di laptop lain: daftarkan SHA-1 debug keystore laptop tersebut di Firebase Console → Project settings → Android app → Add fingerprint.
- Push notification FCM: unduh service account JSON dari Firebase Console → Project settings → Service accounts → Generate new private key, simpan ke `kuygo_backend/storage/app/firebase/service-account.json` (file ini sudah di-ignore git, jangan di-commit). Tanpa file ini backend berjalan dalam mode simulasi (log saja).

## File yang Tidak Di-commit

- `kuygo_backend/.env` (buat sendiri dari `.env.example`)
- `kuygo_backend/vendor/`, `kuygo_passenger_app/build/`, `.dart_tool/`
- Service account FCM (`storage/app/firebase/service-account.json`)
