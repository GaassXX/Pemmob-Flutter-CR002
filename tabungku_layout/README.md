# TabungKu Mobile — Integrasi REST API Berautentikasi Token (GetX + FastAPI JWT)

Proyek Pertemuan 14 Mata Kuliah **Pemrograman Mobile**: Mengintegrasikan aplikasi Flutter **TabungKu Mobile** berbasis manajemen *state* dan navigasi **GetX** dengan layanan backend **TabungKu Cloud (FastAPI)** yang berautentikasi **JWT (JSON Web Token)**.

---

## 👤 Informasi Mahasiswa
- **Nama**: Rizqi Bagas Wicaksono
- **NIM**: 20240801187
- **Kelas**: CR002
- **Program Studi**: Teknik Informatika

---

## ✨ Capaian & Fitur Utama
1. **Antarmuka Responsif dengan Widget Dasar Flutter (Sub-CPMK-1.1)**:
   - Kartu ringkasan tabungan bernuansa *Modern Navy Fintech*, indikator progres target harian, baris aksi cepat (*Menabung*, *Tarik / Keluar*, *Laporan*), filter tipe transaksi, daftar kegiatan dengan *pull-to-refresh*, serta laporan pengeluaran per kategori dan arus kas 7 hari terakhir.
   - Bebas *overflow* pada layar ponsel maupun tablet/web menggunakan `SingleChildScrollView`, `ConstrainedBox`, `Expanded`, dan `FittedBox`.
2. **Manajemen State & Navigasi Berbasis GetX (Sub-CPMK-1.2)**:
   - Navigasi terpusat menggunakan `GetMaterialApp`, rute bernama (`GetPage` di `lib/routes/app_pages.dart`), `HomeBinding`, `Get.toNamed()`, `Get.offAllNamed()`, dan `Get.back()`.
   - *State* reaktif (`.obs` & `Obx`) terpisah secara modular melalui `AuthController`, `KegiatanController`, `LaporanController`, `SettingsController`, dan `ShellController`.
3. **Integrasi Penuh REST API TabungKu Cloud (Sub-CPMK-2.1)**:
   - Mengambil, menampilkan, memfilter, menambah (`POST`), mengubah (`PUT`/`PATCH`), dan menghapus (`DELETE`) data per pengguna melalui lapisan abstraksi `KegiatanRepository`.
   - Permintaan data beranda dan laporan dikirim secara paralel (`Future.wait`) untuk meminimalkan latensi.
4. **Autentikasi JWT & Penanganan Galat Jaringan (Sub-CPMK-2.2)**:
   - Penyimpanan token terenkripsi memakai `flutter_secure_storage` (Keystore di Android / Keychain di iOS).
   - `ApiClient` (pola *Decorator* di atas `http.BaseClient`) otomatis menyisipkan header `Authorization: Bearer <token>`.
   - Penanganan spesifik untuk 3 skenario galat utama: **Tanpa Koneksi / Timeout**, **Token Kedaluwarsa / Tidak Valid (`HTTP 401` -> Auto-Logout)**, dan **Respons Server Gagal (`HTTP 4xx/5xx`)**.

---

## 📂 Struktur Direktori

```text
tabungku_layout/
├── docker-compose.yml               # Orkestrasi MySQL 8.4, FastAPI, & Adminer
├── .env.example                     # Template konfigurasi environment backend
├── backend/                         # REST API TabungKu Cloud (Pertemuan 9 & 10)
│   ├── Dockerfile
│   ├── requirements.txt
│   ├── alembic/                     # Migrasi 0001 (kegiatan) & 0002 (users + JWT)
│   ├── app/
│   │   ├── main.py                  # Inisialisasi FastAPI + CORS
│   │   ├── models.py                # ORM User & Kegiatan (isolasi user_id)
│   │   ├── schemas.py               # Validasi Pydantic
│   │   ├── security.py              # Hash Argon2 & pembuatan/verifikasi JWT
│   │   ├── deps.py                  # Dependency OAuth2 get_current_user
│   │   └── routers/                 # Endpoint /health, /auth, /kegiatan, /laporan
│   ├── scripts/seed_demo.py         # Pengisi akun & transaksi demo
│   └── tests/test_api_jwt.py        # Pengujian otomatis endpoint & isolasi JWT
├── lib/
│   ├── main.dart                    # Entry point & GetMaterialApp
│   ├── config/api_config.dart       # Konfigurasi default Base URL & timeout
│   ├── models/                      # Model Pengguna, Kegiatan, Ringkasan, LaporanHarian
│   ├── services/                    # TokenStorage, ApiException, ApiClient, *Api
│   ├── data/kegiatan_repository.dart# Kontrak & implementasi Repository API
│   ├── controllers/                 # GetX Controllers (Auth, Kegiatan, Laporan, Settings, Shell)
│   ├── routes/                      # AppRoutes & AppPages (GetPage + HomeBinding)
│   ├── pages/                       # Login, Register, Shell, Beranda, Form, Laporan, Pengaturan, Status
│   └── widgets/                     # RingkasanCard, KegiatanTile, GalatView, DialogApiUrl
├── test/
│   ├── auth_dan_galat_test.dart     # Unit test JWT, storage, & 3 skenario galat
│   └── widget_test.dart             # Widget test alur Login -> Tampil -> Tambah -> Auto-Logout 401
└── docs/
    └── LAPORAN_SINGKAT.md           # Laporan rancangan, diagram alur GetX, endpoint, & hasil uji galat
```

---

## 🚀 Cara Menjalankan Aplikasi

### 1. Menjalankan Backend TabungKu Cloud (FastAPI)

#### Opsi A — Menggunakan Docker Compose (Direkomendasikan, sesuai Pertemuan 9 & 10)
Pastikan Docker Engine / Docker Desktop aktif, lalu jalankan dari root folder proyek:

```bash
cp .env.example .env
docker compose up -d --build
```

Isi akun demo beserta transaksi contoh (`rizqi@tabungku.id` / `rahasia123`):

```bash
docker compose exec api python -m scripts.seed_demo
```

- **Swagger UI API**: `http://localhost:8000/docs`
- **Health Check**: `http://localhost:8000/health`
- **Adminer DB UI**: `http://localhost:8081` (Server: `mysql`, User: `tabungku`, Pass: `rahasia_tabungku`, DB: `tabungku`)

#### Opsi B — Menjalankan Langsung secara Lokal (Tanpa Docker, memakai SQLite)
Jika tidak menyalakan Docker, backend tetap dapat dijalankan langsung menggunakan Python 3.11+:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
export DATABASE_URL="sqlite:///./tabungku_lokal.db"
python -m scripts.seed_demo
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

---

### 2. Menjalankan Aplikasi Flutter TabungKu Mobile

Di terminal baru pada root folder `tabungku_layout/`:

```bash
flutter pub get
flutter run
```

Untuk menjalankan di Chrome / Linux Desktop:
```bash
flutter run -d chrome
```

**Akun Demo Siap Pakai** (tersedia tombol pintas **"Akun Demo"** di halaman Login):
- **Email**: `rizqi@tabungku.id`
- **Password**: `rahasia123`

---

## 🔗 Konfigurasi Base URL API

Aplikasi menentukan Base URL bawaan secara otomatis sesuai platform:
- **Android Emulator**: `http://10.0.2.2:8000`
- **Web / Desktop / iOS Simulator**: `http://localhost:8000`

Base URL dapat diubah melalui **dua cara**:
1. **Langsung dari Antarmuka Aplikasi (Tanpa Rebuild)**:
   - Pada halaman **Login**, tekan tombol **`Ubah URL`** pada kartu alamat server di bagian bawah, atau
   - Masuk ke tab **Pengaturan → Base URL REST API**, masukkan alamat IP laptop (mis. `http://192.168.1.10:8000` saat memakai HP fisik di Wi-Fi yang sama), lalu tekan **Simpan**. Konfigurasi disimpan secara persisten di `SharedPreferences`.
2. **Saat Menjalankan / Membangun Aplikasi (`--dart-define`)**:
   ```bash
   flutter run --dart-define=API_URL=http://192.168.1.10:8000
   ```

Gunakan menu **Status Server** (di halaman Login maupun Pengaturan) untuk memverifikasi keterhubungan aplikasi ke endpoint `GET /health`.

---

## 🔐 Alur Autentikasi Token (JWT)

1. **Inisialisasi Sesi (`restoreSession`)**:
   Saat aplikasi dibuka (`main.dart` -> `inisialisasiDependensi()`), `AuthController` memeriksa apakah token JWT dan profil pengguna tersimpan di `SecureTokenStorage` (`FlutterSecureStorage`). Jika ada, `initialRoute` langsung menuju `Routes.home` (`/home`); jika belum, menuju `Routes.login` (`/login`).
2. **Login & Penyimpanan Token**:
   - Pengguna mengirim email dan password dari `LoginPage`.
   - `AuthApi.loginToken()` mengirim `POST /auth/login` berformat standar OAuth2 (`application/x-www-form-urlencoded` dengan field `username` & `password`).
   - Setelah menerima `access_token`, aplikasi mengambil profil pengguna melalui `GET /users/me`, menyimpan token secara terenkripsi di `FlutterSecureStorage`, memperbarui `currentUser.value`, dan menavigasi ke halaman utama lewat `Get.offAllNamed(Routes.home)`.
3. **Otorisasi Setiap Request (`ApiClient`)**:
   - Seluruh layanan (`KegiatanApi`, `LaporanApi`, `AuthApi`) memakai `ApiClient`.
   - `ApiClient` otomatis menyisipkan header `Authorization: Bearer <access_token>` pada setiap permintaan ke endpoint terproteksi. Backend memfilter seluruh query SQL berdasarkan `user_id` dari payload JWT (`sub`) sehingga data antar-pengguna terisolasi sepenuhnya.
4. **Penanganan Token Kedaluwarsa / Tidak Valid (`HTTP 401`)**:
   - Apabila server menolak request pada endpoint terproteksi dengan kode `401 Unauthorized`, `ApiClient` otomatis memanggil `AuthController.handleSessionExpired()`.
   - Token di memori dan `FlutterSecureStorage` dihapus, state halaman dibersihkan, pengguna diarahkan kembali ke `LoginPage` (`Get.offAllNamed(Routes.login)`), dan muncul banner kuning pemberitahuan bahwa sesi telah berakhir.
   - *Catatan Demonstrasi*: Pada tab **Pengaturan**, tersedia menu **"Simulasi Token Kedaluwarsa (HTTP 401)"** untuk mendemonstrasikan mekanisme auto-logout `401` secara langsung saat rekaman uji coba.
5. **Logout Manual**:
   - Menekan tombol **Keluar** di halaman Pengaturan menghapus seluruh data di `FlutterSecureStorage`, mengosongkan controller halaman, dan mengembalikan navigasi ke `Routes.login`.

---

## 🧪 Pengujian Otomatis & Analisis Kode

### Flutter (Unit Test & Widget Test)
```bash
flutter analyze
flutter test --reporter expanded
```
Mencakup pengujian login OAuth2, penyimpanan & pemulihan sesi `TokenStorage`, penyisipan header `Bearer`, alur UI *Login → Tampil Data → Tambah Data*, serta pengujian ketiga skenario galat (*Tanpa Koneksi*, *Token Kedaluwarsa 401 Auto-Logout*, dan *Respons Server Gagal 422/500*).

### Backend FastAPI (`pytest`)
```bash
cd backend
pip install -r requirements-dev.txt
pytest -q
```

---

## 📄 Laporan Proyek
Dokumen laporan rancangan layout, diagram alur state & navigasi GetX, tabel daftar endpoint, dan hasil pengujian skenario galat tersedia pada:
- [docs/LAPORAN_SINGKAT.md](docs/LAPORAN_SINGKAT.md)
