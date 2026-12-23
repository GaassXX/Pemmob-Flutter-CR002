# TabungKu Cloud — Pertemuan 9 (REST API CRUD, Migrasi Alembic & Flutter Service Layer)

Aplikasi manajemen kegiatan harian dan pencatatan keuangan pribadi (**TabungKu Cloud**) untuk Praktikum Pemrograman Mobile Pertemuan 9. Proyek ini memadukan **backend REST API** berbasis FastAPI, SQLAlchemy 2, Alembic, dan MySQL 8.4 (melalui Docker Compose) dengan **aplikasi Flutter** yang memiliki lapisan layanan HTTP teruji (`KegiatanApi`, `LaporanApi`, `HealthService`) di samping penyimpanan lokal SQLite (`DbHelper`).

---

## Arsitektur & Struktur Direktori

```text
pertemuan9/
├── docker-compose.yml            # Orkestrasi layanan mysql, api, dan adminer
├── .env.example                  # Template variabel lingkungan database MySQL
├── backend/
│   ├── Dockerfile                # Image Python 3.12-slim untuk layanan API
│   ├── pyproject.toml            # Konfigurasi linter Ruff
│   ├── requirements.txt          # Dependensi FastAPI, SQLAlchemy, Alembic, PyMySQL
│   ├── start.sh                  # Entrypoint: alembic upgrade head -> uvicorn
│   ├── alembic.ini               # Konfigurasi Alembic (URL dibaca dari app.config)
│   ├── alembic/
│   │   ├── env.py
│   │   ├── script.py.mako
│   │   └── versions/
│   │       └── 0001_buat_tabel_kegiatan.py
│   └── app/
│       ├── config.py             # Pembacaan DATABASE_URL via pydantic-settings
│       ├── database.py           # Engine, SessionLocal, Base, dependency get_db
│       ├── main.py               # Inisialisasi FastAPI dan registrasi router
│       ├── models.py             # Model ORM SQLAlchemy 2 (Kegiatan & enum Tipe)
│       ├── schemas.py            # Skema Pydantic & validasi aturan bisnis
│       └── routers/
│           ├── health.py         # GET /health
│           ├── kegiatan.py       # CRUD /kegiatan dengan filter, sort & pagination
│           └── laporan.py        # Agregasi SQL /laporan/harian & /laporan/rentang
├── lib/
│   ├── main.dart                 # Entry point, tema Material 3 & routing
│   ├── config/
│   │   └── api_config.dart       # Konfigurasi URL API & batasWaktu (10 detik)
│   ├── data/
│   │   └── db_helper.dart        # Helper SQLite lokal (sqflite)
│   ├── models/
│   │   └── kegiatan.dart         # Model Kegiatan, Ringkasan, LaporanHarian (Map & JSON)
│   ├── modul/                    # Berkas modul praktikum pertemuan 9
│   ├── pages/
│   │   ├── shell_page.dart       # Kerangka navigasi 3 tab (Hari Ini, Laporan, Pengaturan)
│   │   ├── beranda_page.dart     # Daftar kegiatan & ringkasan hari ini
│   │   ├── form_kegiatan_page.dart
│   │   ├── laporan_page.dart     # Laporan harian, kategori, dan 7 hari terakhir
│   │   ├── pengaturan_page.dart  # Target tabungan, tema, warna, & alamat API
│   │   └── status_server_page.dart
│   ├── services/
│   │   ├── api_exception.dart    # Parser galat FastAPI (string & validasi 422)
│   │   ├── health_service.dart   # Klien pengecekan GET /health
│   │   ├── kegiatan_api.dart     # Klien HTTP CRUD /kegiatan
│   │   └── laporan_api.dart      # Klien HTTP /laporan/harian & /laporan/rentang
│   ├── state/
│   │   └── pengaturan.dart       # State global & persistensi SharedPreferences
│   ├── utils/
│   │   └── format.dart           # Pemformatan tanggal & mata uang Rupiah
│   └── widgets/
│       ├── kegiatan_tile.dart
│       └── ringkasan_card.dart
└── test/
    ├── db_helper_test.dart       # Unit test SQLite (sqflite_common_ffi)
    ├── health_service_test.dart  # Unit test /health (200, 503, error)
    ├── kegiatan_api_test.dart    # Unit test KegiatanApi dengan MockClient
    └── laporan_api_test.dart     # Unit test LaporanApi dengan MockClient
```

---

## Fitur Utama

### Backend (FastAPI + SQLAlchemy 2 + Alembic + MySQL 8.4)
- **Migrasi Skema Otomatis**: Setiap container `api` dijalankan, `start.sh` mengeksekusi `alembic upgrade head` sebelum menyalakan `uvicorn`.
- **Validasi Aturan Bisnis (`KegiatanInput`)**:
  - `judul` wajib diisi (tidak boleh hanya spasi, panjang 1–100 karakter).
  - `tipe = "tanpa"`: `nominal` otomatis menjadi `0` dan `kategori` menjadi `"-"`.
  - `tipe = "pemasukan"`: `nominal` wajib `> 0` dan `kategori` dinormalisasi ke `"-"`.
  - `tipe = "pengeluaran"`: `nominal` wajib `> 0` dan `kategori` harus salah satu dari `Makan`, `Transport`, `Belajar`, `Hiburan`, `Lainnya`.
- **Validasi Gabungan pada `PATCH`**: Menggabungkan data lama di database dengan field yang dikirim lalu memvalidasi ulang melalui `KegiatanInput` agar data tetap konsisten.
- **Query Laporan di SQL**: Endpoint laporan menggunakan fungsi agregasi SQL (`COUNT`, `SUM(CASE WHEN ...)`, `COALESCE`, `GROUP BY`) langsung di database.

### Mobile (Flutter)
- **Manajemen Kegiatan & Keuangan Lokal**: Pencatatan kegiatan harian beserta pemasukan/pengeluaran, target tabungan harian, mode gelap, dan pilihan warna tema.
- **Lapisan Layanan API**:
  - `KegiatanApi`: mendukung `daftar` (filter `tanggal`, `selesai`, `urut`), `tambah` (`POST`), `ubah` (`PUT`), `setSelesai` (`PATCH`), dan `hapus` (`DELETE`).
  - `LaporanApi`: mendukung `harian(tanggal)` dan `rentang(mulai, sampai)`.
  - `ApiException`: menerjemahkan respons galat FastAPI (`HTTPException` maupun array validasi `422`) menjadi pesan yang siap ditampilkan.
  - `StatusServerPage`: memeriksa koneksi API FastAPI dan status database MySQL secara terpisah.

---

## Ringkasan Endpoint API

| Method | Endpoint | Deskripsi | Kode Sukses |
| :--- | :--- | :--- | :--- |
| `GET` | `/` | Pesan selamat datang & tautan `/docs` | `200` |
| `GET` | `/health` | Cek status API & koneksi MySQL (`503` jika DB mati) | `200` / `503` |
| `GET` | `/kegiatan` | Daftar kegiatan dengan filter (`tanggal`, `tipe`, `selesai`, `q`), urutan (`urut=terbaru\|terlama`), pagination (`limit`, `offset`), dan header `X-Total-Count` | `200` |
| `GET` | `/kegiatan/{id}` | Detail satu kegiatan | `200` (`404` jika tidak ada) |
| `POST` | `/kegiatan` | Tambah kegiatan baru | `201` |
| `PUT` | `/kegiatan/{id}` | Ganti seluruh field kegiatan | `200` |
| `PATCH` | `/kegiatan/{id}` | Ubah sebagian field (mis. `{"selesai": true}`) | `200` |
| `DELETE` | `/kegiatan/{id}` | Hapus kegiatan | `204` |
| `GET` | `/laporan/harian?tanggal=YYYY-MM-DD` | Ringkasan harian & total pengeluaran per kategori | `200` |
| `GET` | `/laporan/rentang?mulai=...&sampai=...` | Ringkasan harian dalam rentang (maks. 31 hari; hari kosong bernilai `0`) | `200` (`400` jika rentang tidak valid) |

---

## Cara Menjalankan

### 1. Menjalankan Backend (Docker Compose)

Pastikan Docker Desktop / Docker Engine berjalan, lalu jalankan dari root folder `pertemuan9/`:

```bash
cp .env.example .env
docker compose up -d --build
```

Layanan yang tersedia setelah container aktif:
- **Swagger UI (Dokumentasi & Uji API)**: http://localhost:8000/docs
- **Health Check**: http://localhost:8000/health
- **Adminer (Database Web UI)**: http://localhost:8081  
  *(System: `MySQL`, Server: `mysql`, Username/Password/Database sesuai `.env`)*
- **MySQL Port di Host**: `localhost:3307`

Perintah verifikasi Alembic di dalam container:

```bash
docker compose exec api alembic current
docker compose exec api alembic check
```

*(Opsional)* Jika ingin menghilangkan garis merah import Python di editor lokal tanpa mengganggu container Docker:

```powershell
python -m venv backend\.venv
backend\.venv\Scripts\pip install -r backend\requirements.txt
```

### 2. Menjalankan Aplikasi Flutter

Prasyarat: Flutter SDK (`Dart ^3.5.3`).

```bash
flutter pub get
flutter run
```

Alamat API default mengarah ke `http://10.0.2.2:8000` (localhost host untuk Android Emulator). Anda dapat mengubahnya melalui:
- Halaman **Pengaturan → Alamat API** di dalam aplikasi, atau
- Flag saat menjalankan aplikasi:
  ```bash
  flutter run --dart-define=API_URL=http://192.168.1.10:8000
  ```

---

## Pengujian & Analisis Kode

Menjalankan analisis statis dan seluruh unit test Flutter (menggunakan `sqflite_common_ffi` dan `MockClient` tanpa memerlukan server aktif):

```bash
flutter analyze
flutter test
```

Cakupan pengujian saat ini (**21 test**):
- `test/db_helper_test.dart`: operasi CRUD SQLite, ringkasan, kategori, dan penanganan tanggal kosong (`COALESCE`).
- `test/health_service_test.dart`: respons `/health` `200`, `503` (API aktif, DB mati), dan kode status error lainnya.
- `test/kegiatan_api_test.dart`: serialisasi `fromJson`/`toJson`, filter `tanggal`/`selesai`/`urut`, `POST` (201), `PUT`, `PATCH`, validasi `422`, dan `404`.
- `test/laporan_api_test.dart`: parsing `LaporanHarian`, rentang tanggal menjadi `DateTime`, dan penanganan error `400`.
