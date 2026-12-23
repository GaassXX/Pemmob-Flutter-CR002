# Laporan Singkat Proyek: Integrasi Aplikasi TabungKu Mobile dengan REST API Berautentikasi Token

**Mata Kuliah**: Pemrograman Mobile (Pertemuan 14)  
**Nama / NIM / Kelas**: Rizqi Bagas Wicaksono / 20240801187 / CR002  
**Capaian Pembelajaran**: Sub-CPMK-1.1, Sub-CPMK-1.2, Sub-CPMK-2.1, Sub-CPMK-2.2  

---

## 1. Rancangan Layout Antarmuka (Sub-CPMK-1.1)

Antarmuka **TabungKu Mobile** dibangun menggunakan widget dasar Flutter dengan pendekatan Material 3 bernuansa *Modern Navy Fintech* (`#1E3A8A`). Seluruh layar dibungkus `SingleChildScrollView` atau `ListView` serta `Center` + `ConstrainedBox(maxWidth: 600)` agar proporsional dan bebas *overflow* di layar ponsel potret maupun tablet/web.

```text
+--------------------------------------------------+   +--------------------------------------------------+
|                  LOGIN PAGE                      |   |           SHELL PAGE (Tab 1: Ringkasan)          |
+--------------------------------------------------+   +--------------------------------------------------+
|  [Header Card Navy: Ikon Celengan + TabungKu]    |   | AppBar: "Ringkasan Tabungan"    [Refresh] [Avatar]|
|  [Banner Peringatan Sesi 401 / Galat Login]      |   |--------------------------------------------------|
|  +--------------------------------------------+  |   | Halo, Rizqi Bagas Wicaksono        [Pilih Tgl]   |
|  | Masuk ke Akun               [⚡ Akun Demo] |  |   | +----------------------------------------------+ |
|  | [TextFormField: Email                    ] |  |   | | RINGKASAN CARD (Navy)               [2/4 ✓]  | |
|  | [TextFormField: Password          [Mata] ] |  |   | | Selisih Tabungan : Rp 40.000 | Target: 50rb | |
|  | [FilledButton : Masuk (Loading Spinner)  ] |  |   | | Pemasukan: Rp 75.000  | Pengeluaran: 35.000 | |
|  |         Belum punya akun? Daftar           |  |   | | [========= LinearProgressIndicator 80% ====] | |
|  +--------------------------------------------+  |   | +----------------------------------------------+ |
|  [Bar Konfigurasi: Base URL API | Ubah | Status] |   |   ( + Menabung )   ( - Tarik )   ( Laporan )     |
+--------------------------------------------------+   | [Chip: Semua] [Pemasukan] [Pengeluaran] [Kegiatan]|
                                                       | Riwayat Transaksi & Kegiatan (Pull-to-Refresh):  |
+--------------------------------------------------+   | +----------------------------------------------+ |
|              FORM KEGIATAN PAGE                  |   | | [✓] [↓] Menabung Uang Saku    + Rp 75.000 🗑 | |
+--------------------------------------------------+   | +----------------------------------------------+ |
| AppBar: "Tambah Catatan Baru"                    |   | | [ ] [↑] Beli Buku • Belajar   - Rp 15.000 🗑 | |
| +----------------------------------------------+ |   | +----------------------------------------------+ |
| | SegmentedButton: [Pemasukan][Pengeluaran][Keg]| |   |                                 (+ Tambah Data)  |
| | [TextFormField: Judul Catatan              ] | |   |--------------------------------------------------|
| | [ListTile     : Pemilih Tanggal Kalender   ] | |   | NavigationBar: [Ringkasan] [Laporan] [Pengaturan]|
| | [TextFormField: Nominal (Rp)               ] | |   +--------------------------------------------------+
| | ChoiceChip    : (Makan)(Transport)(Belajar)  | |
| | [FilledButton : Simpan Data                ] | |
| +----------------------------------------------+ |
+--------------------------------------------------+
```

**Komponen Kunci Antarmuka**:
1. **`LoginPage` & `RegisterPage`**: Form tervalidasi dengan fitur tampil/sembunyikan *password*, indikator *loading* pada tombol submit, banner notifikasi sesi berakhir/galat, serta pintasan konfigurasi Base URL API dan pemeriksaan `/health`.
2. **`ShellPage` & `BerandaPage`**: Navigasi bawah 3 tab (`NavigationBar` + `IndexedStack`), `RingkasanCard` (mengombinasikan `Card`, `Row`, `Column`, `Expanded`, `FittedBox`, dan `LinearProgressIndicator`), tombol aksi cepat, `FilterChip`, serta daftar `KegiatanTile` di dalam `RefreshIndicator`.
3. **`FormKegiatanPage`**: Formulir input transaksi/kegiatan dengan `SegmentedButton<Tipe>`, pemilih tanggal `DatePicker`, pemilih kategori `ChoiceChip`, dan proteksi tombol simpan ganda. Saat terjadi galat jaringan, halaman form **tidak tertutup** sehingga isian pengguna tetap aman.
4. **`LaporanPage` & `PengaturanPage`**: Menampilkan agregasi pengeluaran per kategori, arus kas 7 hari terakhir, profil pengguna dengan tombol *Keluar*, pengaturan target tabungan harian, mode gelap/warna tema, konfigurasi Base URL API, serta tombol simulasi uji token kedaluwarsa.

---

## 2. Diagram Alur State dan Navigasi GetX (Sub-CPMK-1.2)

### A. Arsitektur Navigasi & Reaktivitas State GetX

```mermaid
flowchart TD
    Start(["main() -> inisialisasiDependensi()"]) --> Restore["AuthController.restoreSession()\n(Baca FlutterSecureStorage)"]
    Restore -->|Token Tersedia| HomeRoute["GetMaterialApp initialRoute: /home\n(ShellPage + HomeBinding)"]
    Restore -->|Belum Login| LoginRoute["GetMaterialApp initialRoute: /login\n(LoginPage)"]

    LoginRoute -->|Get.toNamed /register| RegRoute["RegisterPage"]
    LoginRoute -->|Get.toNamed /status-server| StatusRoute["StatusServerPage"]
    LoginRoute -->|Login Sukses -> Get.offAllNamed /home| HomeRoute
    RegRoute -->|Register + Auto-Login -> Get.offAllNamed /home| HomeRoute

    subgraph HomeScope ["Ruang Lingkup Halaman Utama (HomeBinding)"]
        ShellCtrl["ShellController\n(tabIndex.obs)"]
        KegCtrl["KegiatanController\n(daftarKegiatan.obs, ringkasan.obs,\nisLoading.obs, galat.obs)"]
        LapCtrl["LaporanController\n(ringkasanHarian.obs, perKategori.obs,\ntujuhHari.obs)"]
    end

    HomeRoute --> HomeScope
    HomeScope -->|Get.toNamed /kegiatan/form| FormRoute["FormKegiatanPage\n(Tambah / Ubah Data)"]
    FormRoute -->|Simpan Sukses -> Get.back + Segarkan State| KegCtrl
    HomeScope -->|Logout / HTTP 401 Token Expired\nGet.offAllNamed /login| LoginRoute
```

### B. Alur Autentikasi Token & Penanganan Sesi Kedaluwarsa

```mermaid
sequenceDiagram
    participant UI as Halaman Flutter (Obx)
    participant Ctrl as AuthController / KegiatanController
    participant Client as ApiClient (Decorator)
    participant Store as SecureTokenStorage
    participant API as FastAPI TabungKu Cloud

    UI->>Ctrl: login(email, password)
    Ctrl->>API: POST /auth/login (OAuth2 form username & password)
    API-->>Ctrl: 200 OK {"access_token": "eyJ..."}
    Ctrl->>API: GET /users/me (Authorization: Bearer eyJ...)
    API-->>Ctrl: 200 OK Profil Pengguna
    Ctrl->>Store: Simpan access_token & profil terenkripsi
    Ctrl-->>UI: Get.offAllNamed('/home')

    UI->>Ctrl: muatData() / simpanKegiatan()
    Ctrl->>Client: Request GET/POST /kegiatan
    Client->>Client: Sisipkan Header Authorization: Bearer <token>
    Client->>API: Kirim HTTP Request
    alt Token Valid (200 / 201)
        API-->>Client: Data JSON Milik user_id
        Client-->>Ctrl: Perbarui RxList / Ringkasan (.obs)
        Ctrl-->>UI: Render Ulang Otomatis (Obx)
    else Token Kedaluwarsa / Tidak Valid (401 Unauthorized)
        API-->>Client: 401 {"detail": "Token tidak valid atau sudah kedaluwarsa"}
        Client->>Ctrl: onUnauthorized -> handleSessionExpired()
        Ctrl->>Store: hapusSemua()
        Ctrl-->>UI: Get.offAllNamed('/login') + Banner Sesi Berakhir
    end
```

---

## 3. Daftar Endpoint REST API yang Dipakai (Sub-CPMK-2.1)

Seluruh endpoint mengarah ke layanan **TabungKu Cloud (FastAPI)** dari Pertemuan 9 dan 10:

| No | Method | Path Endpoint | Autentikasi | Request (Query / Body) | Respons Sukses & Galat Utama |
| :-: | :--- | :--- | :---: | :--- | :--- |
| 1 | `GET` | `/health` | Publik | - | `200` Status API & versi DB; `503` bila DB mati |
| 2 | `POST` | `/auth/register` | Publik | JSON `{nama, email, password}` | `201` `UserOut`; `409` Email terdaftar; `422` Validasi |
| 3 | `POST` | `/auth/login` | Publik | Form `username` (email) & `password` | `200` `{access_token, token_type}`; `401` Salah kredensial |
| 4 | `GET` | `/users/me` | Bearer JWT | - | `200` Profil pengguna aktif; `401` Token tidak valid |
| 5 | `PATCH` | `/users/me` | Bearer JWT | JSON `{target_harian}` | `200` Profil terbaru dengan target harian baru |
| 6 | `GET` | `/kegiatan` | Bearer JWT | Query `tanggal`, `tipe`, `q`, `urut` | `200` Array `KegiatanOut` milik pengguna aktif |
| 7 | `POST` | `/kegiatan` | Bearer JWT | JSON `{judul, tanggal, selesai, tipe, nominal, kategori}` | `201` `KegiatanOut` baru; `401` Token invalid; `422` Validasi |
| 8 | `PUT` | `/kegiatan/{id}` | Bearer JWT | JSON lengkap `KegiatanInput` | `200` `KegiatanOut`; `404` Tidak ada / milik user lain |
| 9 | `PATCH` | `/kegiatan/{id}` | Bearer JWT | JSON parsial, mis. `{"selesai": true}` | `200` `KegiatanOut`; `404` Tidak ada; `422` Validasi |
| 10 | `DELETE` | `/kegiatan/{id}` | Bearer JWT | - | `204` Tanpa isi; `404` Tidak ditemukan |
| 11 | `GET` | `/laporan/harian` | Bearer JWT | Query `tanggal=YYYY-MM-DD` | `200` Ringkasan harian & agregasi per kategori |
| 12 | `GET` | `/laporan/rentang` | Bearer JWT | Query `mulai=YYYY-MM-DD&sampai=...` | `200` Array ringkasan harian (maks. 31 hari) |

---

## 4. Hasil Pengujian Skenario Galat & Panduan Demonstrasi (Sub-CPMK-2.2)

### A. Tabel Hasil Pengujian Skenario Galat

| No | Skenario Kondisi Galat | Cara Pengujian / Pemicu | Respons Teknis | Perilaku Aplikasi Flutter | Status |
| :-: | :--- | :--- | :--- | :--- | :---: |
| 1 | **Tanpa Koneksi / Server Mati** | Mematikan container API (`docker compose stop api`) atau mengubah Base URL ke port tidak aktif lalu memuat/menyimpan data. | `SocketException` / `TimeoutException` -> `JenisGalat.tanpaKoneksi` | Halaman menampilkan `GalatView` berikon awan putus, pesan *"Tidak dapat terhubung ke server"*, tombol **Coba Lagi** & **Cek Server**. Pada form tambah data, muncul Snackbar galat dan **form tidak tertutup** sehingga input aman. | **Lulus** |
| 2 | **Login Kredensial Salah** | Memasukkan password yang salah pada `LoginPage`. | `HTTP 401` pada `/auth/login` -> `JenisGalat.kredensialSalah` | Menampilkan banner merah *"Email atau password salah"*, token tidak disimpan, dan tidak memicu pesan sesi kedaluwarsa. | **Lulus** |
| 3 | **Token Kedaluwarsa / Tidak Valid** | Masa berlaku JWT habis atau menekan menu **Pengaturan → Simulasi Token Kedaluwarsa (HTTP 401)**. | `HTTP 401` pada endpoint terproteksi -> `JenisGalat.tokenKedaluwarsa` | `ApiClient` memicu `handleSessionExpired()`: menghapus token dari `FlutterSecureStorage`, mereset state, mengarahkan ke `LoginPage` (`Get.offAllNamed`), dan menampilkan banner kuning *"Sesi Anda telah berakhir"*. | **Lulus** |
| 4 | **Validasi Gagal / Konflik Data** | Mendaftarkan email yang sudah terdaftar (`409`) atau mengirim nominal `<= 0` ke API (`422`). | `HTTP 409` / `HTTP 422` -> `JenisGalat.validasi` | `ApiException.dariRespons` mengekstrak detail pesan validasi FastAPI dan menampilkannya secara jelas ke pengguna. | **Lulus** |
| 5 | **Respons Server Gagal (`5xx`)** | Database MySQL dimatikan (`503` pada `/health`) atau kegagalan internal server (`500`). | `HTTP 500` / `HTTP 503` -> `JenisGalat.serverGagal` | Tidak terjadi *crash*; `GalatView` menampilkan lencana `HTTP 500/503` beserta pesan gangguan layanan dan tombol **Coba Lagi**. | **Lulus** |
| 6 | **Isolasi Data Antar-Pengguna** | Login sebagai Akun B (`budi@contoh.id`) lalu memeriksa daftar kegiatan Akun A (`rizqi@tabungku.id`). | Filter `user_id` di SQL & `HTTP 404` bila akses lintas ID | Akun B hanya melihat datanya sendiri; percobaan ubah/hapus ID milik Akun A ditolak `404`. | **Lulus** |

### B. Urutan Rekaman Demonstrasi (Deliverable 4 — Durasi ±3–5 Menit)
1. **Cek Koneksi Server**: Buka aplikasi di halaman **Login**, ketuk **Status** untuk memperlihatkan koneksi `GET /health` aktif (`API OK` & `Database OK`).
2. **Autentikasi & Penyimpanan Sesi**: Ketuk **Akun Demo** (`rizqi@tabungku.id`) lalu **Masuk** -> aplikasi berpindah ke **Ringkasan Tabungan** dan menampilkan saldo, target, serta daftar transaksi dari API. Tutup dan buka kembali aplikasi untuk membuktikan sesi JWT pulih otomatis dari `FlutterSecureStorage`.
3. **Tambah Data & Laporan**: Ketuk **Tambah Data** (atau **Menabung**), isi judul & nominal, lalu **Simpan Data** -> daftar transaksi dan kartu ringkasan langsung bertambah secara reaktif (`Obx`). Buka tab **Laporan** untuk menampilkan grafik kategori & arus kas 7 hari.
4. **Demonstrasi Penanganan Galat**:
   - Buka tab **Pengaturan → Simulasi Token Kedaluwarsa (HTTP 401)** -> tunjukkan aplikasi otomatis menghapus sesi dan kembali ke halaman **Login** dengan banner peringatan sesi berakhir.
   - Login kembali, matikan backend (`docker compose stop api`), tarik layar untuk *refresh* -> tunjukkan tampilan **Tidak Dapat Terhubung ke Server** beserta tombol **Coba Lagi**, lalu nyalakan kembali backend (`docker compose start api`) dan tekan **Coba Lagi** hingga data kembali tampil.
