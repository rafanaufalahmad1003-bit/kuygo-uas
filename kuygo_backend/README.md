# KuyGo Backend

Backend Laravel 10 untuk aplikasi KuyGo: database MariaDB/MySQL, REST API JSON, dan Admin Dashboard web (Blade + CSS, tanpa build Node/Vite).

## Fitur

- **REST API** (`/api/*`) dengan autentikasi header `X-API-KEY`:
  - CRUD Penumpang (`passengers`), Driver (`drivers`), Pesanan (`orders`)
  - Ringkasan statistik (`stats`)
  - Filter pencarian (`q`), filter status, filter `passenger_id`/`driver_id` pada pesanan, dan paginasi 20 baris per halaman
- **Integrasi pihak ketiga** (aktif otomatis bila key diisi di `.env`; tanpa key memakai mode simulasi/fallback agar demo tetap jalan):
  - **Midtrans Snap** (pembayaran otomatis GoPay/DANA/QRIS/VA bank, sinkronisasi status transaksi, dan webhook notification bertanda tangan SHA-512)
  - **RajaOngkir / Komerce** (tarif ekspedisi JNE, J&T, SiCepat, AnterAja, POS)
  - **Google Maps Platform** (Geocoding & Directions; fallback Nominatim OpenStreetMap dan estimasi jarak)
  - **Firebase Cloud Messaging (HTTP v1)** — push notification otomatis: order baru dikirim ke driver, perubahan status order dikirim ke penumpang. Token perangkat didaftarkan aplikasi lewat `POST /api/device-tokens`. Tanpa service account, pengiriman disimulasikan dan dicatat ke log
- **Terhubung ke aplikasi Flutter** (passenger & driver) lewat `ApiService` di `kuygo_passenger_app/lib/core/services/api_service.dart`
- **Admin Dashboard** (`/admin`) dengan login:
  - Ringkasan statistik, pesanan terbaru, dan grafik status pesanan (tabel)
  - Kelola pengguna, driver, dan pesanan: cari, filter, ubah status, hapus
  - Halaman **Pembayaran** (`/admin/payments`): daftar transaksi, total lunas, filter status/metode
  - Tabel driver menampilkan status online, **koordinat GPS** (link ke Google Maps), dan link foto dokumen (kendaraan, STNK, SIM)
  - Foto dokumen driver diunggah aplikasi ke backend (`POST /api/driver-documents`) dan disimpan di `storage/app/public/driver-docs`
- **Database** 5 tabel: `passengers`, `drivers`, `orders`, `payments`, `device_tokens` (+ tabel bawaan Laravel `users` untuk admin)
- **Seeder** data contoh: 1 admin, 6 penumpang, 5 driver, 12 pesanan
- **Feature test** PHPUnit (30 test, 181 assertion) memakai SQLite in-memory

## Deploy Docker / Railway

Repo ini menyertakan `Dockerfile`, `docker/` (Apache listen `$PORT`, entrypoint `config:clear`, `migrate --force`, seed bila database kosong, `storage:link`), dan `railway.json`.

- Live: **https://kuygo-backend-production.up.railway.app** (API `/api`, admin `/admin`)
- Service Railway: `kuygo-backend` + database MySQL (variabel `DB_HOST=${{MySQL.MYSQLHOST}}` dst.), `APP_ENV=production`, `APP_DEBUG=false`, `LOG_CHANNEL=stderr`, `APP_URL`/`ASSET_URL` diisi domain Railway.
- Kredensial sensitif diisi lewat Railway Variables: `APP_KEY`, `MIDTRANS_SERVER_KEY`, `FIREBASE_SERVICE_ACCOUNT` (isi JSON service account).
- Deploy ulang manual: `railway up -s kuygo-backend --ci` dari folder `kuygo_backend`.

## Kebutuhan

- PHP >= 8.1 (XAMPP: `C:\xampp\php\php.exe`)
- MariaDB / MySQL (XAMPP: `C:\xampp\mysql\bin`)
- Composer

## Instalasi

```bash
cd kuygo_backend

# 1. Dependency PHP
C:\xampp\php\php.exe C:\Users\USER\.config\herd\bin\composer.phar install

# 2. Salin konfigurasi
cp .env.example .env
C:\xampp\php\php.exe artisan key:generate
```

Edit `.env` sesuai database lokal:

```env
APP_NAME=KuyGo
APP_URL=http://127.0.0.1:8000

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=kuygo
DB_USERNAME=root
DB_PASSWORD=

API_TOKEN=kuygo-dev-token-2026
```

Buat database `kuygo` (mis. lewat phpMyAdmin atau `CREATE DATABASE kuygo;`), lalu:

```bash
# 3. Migrasi + isi data contoh
C:\xampp\php\php.exe artisan migrate:fresh --seed

# 4. Symlink folder upload publik (wajib agar foto dokumen driver bisa dibuka di browser)
C:\xampp\php\php.exe artisan storage:link

# 5. Jalankan server
C:\xampp\php\php.exe artisan serve --host=127.0.0.1 --port=8000
```

## Akun Admin

Buka `http://127.0.0.1:8000/admin` (otomatis diarahkan ke halaman login):

| Email | Password |
|---|---|
| `admin@kuygo.id` | `admin12345` |

## REST API

Base URL: `http://127.0.0.1:8000/api`

Semua endpoint wajib menyertakan header:

```
X-API-KEY: kuygo-dev-token-2026
Accept: application/json
```

Tanpa header / token salah akan mendapat `401`:
`{"success":false,"message":"API token tidak valid. Sertakan header X-API-KEY."}`

### Endpoint

| Method | Path | Keterangan |
|---|---|---|
| GET | `/stats` | Statistik ringkas |
| GET | `/passengers` | Daftar penumpang (`?q=`, `?status=active\|suspended`) |
| POST | `/passengers` | Tambah penumpang |
| GET | `/passengers/{id}` | Detail penumpang + pesanan |
| PUT/PATCH | `/passengers/{id}` | Ubah penumpang |
| DELETE | `/passengers/{id}` | Hapus penumpang |
| GET | `/drivers` | Daftar driver (`?q=`, `?status=pending\|approved\|suspended`) |
| POST | `/drivers` | Tambah driver |
| GET | `/drivers/{id}` | Detail driver + pesanan |
| PUT/PATCH | `/drivers/{id}` | Ubah driver |
| DELETE | `/drivers/{id}` | Hapus driver |
| POST | `/driver-documents` | Upload foto dokumen driver (multipart `file` gambar JPG/PNG/WebP maks 5 MB + `type`: `vehicle\|stnk\|sim`); respons berisi `data.url` = `/storage/driver-docs/...` |
| GET | `/orders` | Daftar pesanan (`?q=`, `?status=`, `?payment_status=`, `?passenger_id=`, `?driver_id=`) |
| POST | `/orders` | Buat pesanan (kode otomatis `KYG-yymmdd-XXXXX` bila kosong) |
| GET | `/orders/{id}` | Detail pesanan + penumpang + driver + pembayaran |
| PUT/PATCH | `/orders/{id}` | Ubah pesanan |
| DELETE | `/orders/{id}` | Hapus pesanan (pembayaran ikut terhapus) |
| POST | `/orders/{id}/payments/snap` | Minta transaksi Midtrans Snap (`{"method":"gopay\|dana\|transfer_bank"}`); tanpa key Midtrans langsung menandai lunas (mode simulasi) |
| POST | `/orders/{id}/payments/sync` | Cek status transaksi terakhir langsung ke Midtrans Core API lalu perbarui `payments`/`orders` (pengganti webhook saat backend berjalan lokal) |
| POST | `/payments/midtrans/notification` | Webhook Midtrans (tanpa `X-API-KEY`, diverifikasi lewat signature SHA-512) |
| POST | `/shipping/rates` | Tarif ekspedisi (`origin`, `destination`, `weight` gram, `courier` opsional) |
| GET | `/maps/places?q=` | Pencarian tempat (Google Geocoding, fallback Nominatim) |
| GET | `/maps/directions?origin_lat=&origin_lng=&destination_lat=&destination_lng=` | Jarak & durasi berkendara (Google Directions, fallback estimasi) |
| POST | `/device-tokens` | Daftarkan/perbarui token FCM perangkat (`token`, `platform`, `role`: `passenger\|driver`, `email` opsional) |

Format daftar:

```json
{
  "success": true,
  "data": [ ... ],
  "meta": { "current_page": 1, "last_page": 1, "total": 12 }
}
```

Contoh:

```bash
curl -H "X-API-KEY: kuygo-dev-token-2026" http://127.0.0.1:8000/api/stats
curl -H "X-API-KEY: kuygo-dev-token-2026" "http://127.0.0.1:8000/api/drivers?status=approved&q=ahmad"
```

Bila pesanan disimpan dengan `payment_status=paid` dan `fare > 0`, backend otomatis membuat baris di tabel `payments` (status `paid`, `paid_at` terisi).

## Integrasi Pihak Ketiga

Isi key berikut di `.env` untuk mengaktifkan layanan asli. Bila dibiarkan kosong, backend otomatis memakai mode simulasi/fallback (respons berisi `"simulated": true` atau `"source": "osm"/"estimate"`).

```env
# Midtrans (Sandbox: dapatkan Server Key & Client Key di dashboard Midtrans)
MIDTRANS_SERVER_KEY=
MIDTRANS_CLIENT_KEY=
MIDTRANS_IS_PRODUCTION=false

# RajaOngkir / Komerce (https://rajaongkir.komerce.id)
RAJAONGKIR_API_KEY=
RAJAONGKIR_BASE_URL=https://rajaongkir.komerce.id/api/v1

# Google Maps Platform (aktifkan Geocoding API & Directions API)
GOOGLE_MAPS_API_KEY=

# Firebase Cloud Messaging HTTP v1 (path file JSON service account atau isi JSON-nya)
FIREBASE_PROJECT_ID=kuy-go-project
FIREBASE_SERVICE_ACCOUNT=
```

- **Midtrans**: alur `POST /orders/{id}/payments/snap` membuat baris `payments` berstatus `pending`, lalu memanggil Snap API dengan `order_id = {order_code}-P{payment_id}`. Aplikasi Flutter membuka `redirect_url` di WebView; setelah pembayaran selesai Midtrans memanggil webhook `POST /payments/midtrans/notification` (signature `sha512(order_id.status_code.gross_amount.server_key)`), yang mengubah `payments.status` dan `orders.payment_status` menjadi `paid`. Karena webhook tidak bisa menjangkau backend lokal (`127.0.0.1`), aplikasi Flutter memanggil `POST /orders/{id}/payments/sync` setelah WebView tertutup: backend menanyakan status transaksi ke Midtrans Core API (`/v2/{order_id}/status`) dan menandai lunas bila `capture`/`settlement`, atau gagal bila `expire`/`cancel`/`deny`/`failure`. Untuk produksi, ekspos server dengan domain publik lalu isi URL notification di dashboard Midtrans (`https://<domain>/api/payments/midtrans/notification`).
- **RajaOngkir**: `/shipping/rates` mencari ID kota tujuan lalu memanggil `/calculate/domestic-cost` (form: origin, destination, weight, courier) dengan header `key`. Tanpa key, dipakai katalog tarif simulasi (JNE OKE/REG, J&T EZ, SiCepat REG/BEST, AnterAja REG, POS Kilat Khusus).
- **Google Maps**: `/maps/places` memakai Geocoding API; `/maps/directions` memakai Directions API. Tanpa key, pencarian memakai Nominatim OpenStreetMap dan rute memakai estimasi haversine × 1,3.
- **Firebase Cloud Messaging**: unduh service account dari Firebase Console → Project settings → Service accounts → Generate new private key, simpan sebagai `storage/app/firebase/service-account.json` (atau isi path/JSON-nya di `FIREBASE_SERVICE_ACCOUNT`). `FcmService` menandatangani JWT RS256, mengambil access token OAuth2, lalu mengirim ke `https://fcm.googleapis.com/v1/projects/{project_id}/messages:send`. Pemicu: `POST /api/orders` (role `driver`) dan perubahan `status` order lewat API maupun admin (role `passenger`). Bila kredensial belum ada, pengiriman disimulasikan ke log (`simulated: true`, tidak ada request keluar).
- Pengujian otomatis (`tests/Feature/ThirdPartyTest.php`, `tests/Feature/FcmTest.php`) memakai `Http::fake()` sehingga tidak membutuhkan key asli maupun koneksi internet.

## Struktur Data

- `passengers`: id, name, email (unik), phone, photo_url, auth_provider (`email`/`google`), status (`active`/`suspended`)
- `drivers`: id, name, email (unik), phone, address, birth_date, vehicle_category (`Motor`/`Mobil`), vehicle_brand, plate_number, stnk_number, sim_number, vehicle_photo_url, stnk_photo_url, sim_photo_url, status (`pending`/`approved`/`suspended`), is_online, latitude, longitude, rating
- `orders`: id, order_code (unik), passenger_id, driver_id, pickup_address, destination_address, ride_type (`KuyRide Motor`/`KuyCar Mobil`/dll), distance_km, duration_minutes, fare, payment_method, payment_status (`unpaid`/`paid`/`refunded`), status (`pending`/`accepted`/`on_trip`/`completed`/`cancelled`), ordered_at
- `payments`: id, order_id, method, amount, status (`pending`/`paid`/`failed`), paid_at
- `device_tokens`: id, token (unik), platform, role (`passenger`/`driver`), email (opsional)

## Integrasi Flutter

Aplikasi Flutter (`kuygo_passenger_app`) memakai `ApiService` singleton untuk semua operasi database lewat REST API:

| Fitur aplikasi | Panggilan API |
|---|---|
| Login/daftar penumpang (email/Google) | `GET /passengers?q=` lalu `POST /passengers` bila belum ada |
| Pesan sekarang | `POST /orders` (status `pending`) |
| Driver ditemukan | `PATCH /orders/{id}` status `accepted` + `driver_id` (dicari lewat plat nomor) |
| Perjalanan berjalan | `PATCH /orders/{id}` status `on_trip` |
| Selesaikan perjalanan | `PATCH /orders/{id}` status `completed` |
| Bayar tunai | `PATCH /orders/{id}` `payment_status=paid` (backend mencatat baris `payments`) |
| Bayar non-tunai (GoPay/DANA/Transfer) | `POST /orders/{id}/payments/snap` → buka `redirect_url` di WebView → `POST /orders/{id}/payments/sync` untuk cek status ke Midtrans (fallback `GET /orders/{id}`); webhook Midtrans juga mengonfirmasi lunas |
| KuyGo Kirim (ekspedisi) | `POST /shipping/rates` lalu `POST /orders` dengan `ride_type` `KuyGo Kirim - JNE REG` |
| Pencarian lokasi | `GET /maps/places?q=` (fallback Nominatim di aplikasi bila backend kosong) |
| Jarak & durasi rute | `GET /maps/directions` di halaman Pilih Layanan |
| Riwayat perjalanan | `GET /orders?passenger_id=` |
| Daftar/edit profil driver | `POST /drivers` atau `PATCH /drivers/{id}` (cari via email) |
| Upload foto dokumen driver (kendaraan/STNK/SIM) | `POST /driver-documents` (multipart) → URL disimpan ke `vehicle_photo_url`/`stnk_photo_url`/`sim_photo_url` lewat `syncDriver` |
| Toggle online driver | `PATCH /drivers/{id}` `is_online` + `latitude`/`longitude` |
| Registrasi token push | `POST /device-tokens` (otomatis dari `NotificationService` saat FCM token tersedia) |
| Chat penumpang ↔ driver | Firestore real-time (`chats/{sessionId}/messages`), bukan lewat REST API |

Konfigurasi alamat backend lewat `--dart-define` saat menjalankan aplikasi:

```bash
# Android Emulator (default sudah mengarah ke 10.0.2.2:8000)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api --dart-define=API_KEY=kuygo-dev-token-2026

# HP fisik satu jaringan Wi-Fi (ganti dengan IP LAN PC, contoh 192.168.1.10)
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api --dart-define=API_KEY=kuygo-dev-token-2026
```

Catatan:

- Default `API_BASE_URL` = `http://10.0.2.2:8000/api` dan `API_KEY` = `kuygo-dev-token-2026` (ada di `api_service.dart`).
- Saat diuji di HP fisik, jalankan server dengan `--host=0.0.0.0` dan pastikan HP dan PC berada di jaringan yang sama.
- `AndroidManifest.xml` sudah mengizinkan `INTERNET` dan `usesCleartextTraffic="true"` untuk akses HTTP lokal saat pengembangan.
- Semua kegagalan jaringan ditangani aman: aplikasi tetap berjalan dan menampilkan pesan singkat, tanpa crash.

## Pengujian

```bash
C:\xampp\php\php.exe artisan test
```

Test memakai SQLite in-memory (`phpunit.xml`), jadi tidak mengubah data di MariaDB. Total 30 test / 181 assertion (termasuk `ThirdPartyTest` untuk Midtrans, RajaOngkir, Google Maps, `FcmTest` untuk registrasi token + pengiriman HTTP v1 dengan `Http::fake`, dan test upload dokumen driver).

## Catatan

- Ganti `API_TOKEN` dan password admin sebelum dipakai di luar demo lokal.
- `.env` tidak ikut commit (lihat `.gitignore`); gunakan `.env.example` sebagai acuan.
