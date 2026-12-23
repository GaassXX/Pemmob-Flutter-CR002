import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku_layout/controllers/auth_controller.dart';
import 'package:tabungku_layout/models/kegiatan.dart';
import 'package:tabungku_layout/services/api_client.dart';
import 'package:tabungku_layout/services/api_exception.dart';
import 'package:tabungku_layout/services/auth_api.dart';
import 'package:tabungku_layout/services/kegiatan_api.dart';
import 'package:tabungku_layout/services/laporan_api.dart';
import 'package:tabungku_layout/services/token_storage.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  group('Autentikasi JWT & Penyimpanan Token (Sub-CPMK-2.2)', () {
    test('Login berhasil mengirim form OAuth2, mengambil profil, dan menyimpan sesi',
        () async {
      String? contentTypeLogin;
      String? bodyLogin;

      final mockHttp = MockClient((req) async {
        if (req.url.path == '/auth/login') {
          contentTypeLogin = req.headers['content-type'];
          bodyLogin = req.body;
          return http.Response(
            jsonEncode({'access_token': 'jwt_token_valid_123', 'token_type': 'bearer'}),
            200,
          );
        }
        if (req.url.path == '/users/me') {
          expect(req.headers['Authorization'], 'Bearer jwt_token_valid_123');
          return http.Response(
            jsonEncode({
              'id': 1,
              'nama': 'Rizqi Bagas Wicaksono',
              'email': 'rizqi@tabungku.id',
              'target_harian': 50000,
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final storage = MemoryTokenStorage();
      final auth = AuthController(storage: storage);
      final apiClient = ApiClient(
        inner: mockHttp,
        tokenReader: () => auth.accessToken,
        onUnauthorized: auth.handleSessionExpired,
      );
      auth.authApi = AuthApi(
        client: apiClient,
        baseUrlReader: () => 'http://localhost:8000',
      );

      final sukses = await auth.login(
        email: 'rizqi@tabungku.id',
        password: 'rahasia123',
        navigate: false,
      );

      expect(sukses, isTrue);
      expect(contentTypeLogin, contains('application/x-www-form-urlencoded'));
      expect(bodyLogin, contains('username=rizqi%40tabungku.id'));
      expect(auth.isLoggedIn, isTrue);
      expect(auth.accessToken, 'jwt_token_valid_123');
      expect(auth.currentUser.value?.nama, 'Rizqi Bagas Wicaksono');
      expect(await storage.baca('access_token'), 'jwt_token_valid_123');
    });

    test('Login kredensial salah (401) menampilkan pesan galat tanpa menyimpan token',
        () async {
      final mockHttp = MockClient((req) async {
        return http.Response(
          jsonEncode({'detail': 'Email atau password salah'}),
          401,
        );
      });

      final storage = MemoryTokenStorage();
      final auth = AuthController(storage: storage);
      auth.authApi = AuthApi(
        client: ApiClient(
          inner: mockHttp,
          tokenReader: () => auth.accessToken,
          onUnauthorized: auth.handleSessionExpired,
        ),
        baseUrlReader: () => 'http://localhost:8000',
      );

      final sukses = await auth.login(
        email: 'rizqi@tabungku.id',
        password: 'salahpassword',
        navigate: false,
      );

      expect(sukses, isFalse);
      expect(auth.isLoggedIn, isFalse);
      expect(auth.errorMessage.value, 'Email atau password salah');
      expect(auth.sessionNotice.value, isNull);
      expect(await storage.baca('access_token'), isNull);
    });

    test('Sesi dipulihkan dari TokenStorage dan ApiClient menyisipkan Bearer token',
        () async {
      final storage = MemoryTokenStorage();
      await storage.tulis('access_token', 'token_tersimpan_abc');
      await storage.tulis(
        'profil_pengguna',
        jsonEncode({
          'id': 7,
          'nama': 'Rizqi Bagas',
          'email': 'rizqi@tabungku.id',
          'target_harian': 40000,
        }),
      );

      final auth = AuthController(storage: storage);
      await auth.restoreSession();
      expect(auth.isLoggedIn, isTrue);
      expect(auth.currentUser.value?.id, 7);

      String? headerAuthTerbaca;
      final mockHttp = MockClient((req) async {
        headerAuthTerbaca = req.headers['Authorization'];
        return http.Response(jsonEncode([]), 200);
      });

      final kegiatanApi = KegiatanApi(
        client: ApiClient(
          inner: mockHttp,
          tokenReader: () => auth.accessToken,
          onUnauthorized: auth.handleSessionExpired,
        ),
        baseUrlReader: () => 'http://localhost:8000',
      );

      await kegiatanApi.daftar(tanggal: '2026-11-14');
      expect(headerAuthTerbaca, 'Bearer token_tersimpan_abc');
    });
  });

  group('Penanganan 3 Kondisi Galat Jaringan & Server (Sub-CPMK-2.2)', () {
    test('1. Tanpa koneksi (SocketException / TimeoutException) -> JenisGalat.tanpaKoneksi',
        () async {
      final mockOffline = MockClient((_) async {
        throw const SocketException('Connection refused');
      });

      final kegiatanApi = KegiatanApi(
        client: ApiClient(
          inner: mockOffline,
          tokenReader: () => 'token_aktif',
        ),
        baseUrlReader: () => 'http://localhost:8000',
      );

      await expectLater(
        () => kegiatanApi.daftar(tanggal: '2026-11-14'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.jenis, 'jenis', JenisGalat.tanpaKoneksi)
              .having(
                (e) => e.pesan,
                'pesan',
                contains('Tidak dapat terhubung ke server'),
              ),
        ),
      );

      final errTimeout = ApiException.dariError(TimeoutException('10s'));
      expect(errTimeout.isTanpaKoneksi, isTrue);
    });

    test('2. Token kedaluwarsa (HTTP 401 pada endpoint terproteksi) -> Auto-Logout',
        () async {
      final storage = MemoryTokenStorage();
      await storage.tulis('access_token', 'token_lama_expired');
      await storage.tulis(
        'profil_pengguna',
        jsonEncode({
          'id': 1,
          'nama': 'Rizqi',
          'email': 'rizqi@tabungku.id',
          'target_harian': 50000,
        }),
      );

      final auth = AuthController(storage: storage);
      await auth.restoreSession();
      expect(auth.isLoggedIn, isTrue);

      final mock401 = MockClient((_) async {
        return http.Response(
          jsonEncode({'detail': 'Token tidak valid atau sudah kedaluwarsa'}),
          401,
        );
      });

      final kegiatanApi = KegiatanApi(
        client: ApiClient(
          inner: mock401,
          tokenReader: () => auth.accessToken,
          onUnauthorized: auth.handleSessionExpired,
        ),
        baseUrlReader: () => 'http://localhost:8000',
      );

      await expectLater(
        () => kegiatanApi.daftar(tanggal: '2026-11-14'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.jenis,
            'jenis',
            JenisGalat.tokenKedaluwarsa,
          ),
        ),
      );

      // Token harus terhapus dan sesi berakhir otomatis.
      expect(auth.isLoggedIn, isFalse);
      expect(await storage.baca('access_token'), isNull);
      expect(auth.sessionNotice.value, contains('Sesi Anda telah berakhir'));
    });

    test('3. Respons server gagal (HTTP 500/503 & validasi 422) diparsing dengan benar',
        () async {
      final mock500 = MockClient((req) async {
        if (req.method == 'POST') {
          return http.Response(
            jsonEncode({
              'detail': [
                {
                  'loc': ['body', 'nominal'],
                  'msg': 'Value error, nominal wajib lebih dari 0 untuk pemasukan/pengeluaran',
                }
              ]
            }),
            422,
          );
        }
        return http.Response('Internal Server Error', 500);
      });

      final laporanApi = LaporanApi(
        client: mock500,
        baseUrlReader: () => 'http://localhost:8000',
      );
      final kegiatanApi = KegiatanApi(
        client: mock500,
        baseUrlReader: () => 'http://localhost:8000',
      );

      await expectLater(
        () => laporanApi.harian('2026-11-14'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.jenis, 'jenis', JenisGalat.serverGagal)
              .having((e) => e.kode, 'kode', 500),
        ),
      );

      await expectLater(
        () => kegiatanApi.tambah(
          const Kegiatan(
            judul: 'Tes',
            tanggal: '2026-11-14',
            tipe: Tipe.pemasukan,
            nominal: 0,
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.jenis, 'jenis', JenisGalat.validasi)
              .having((e) => e.kode, 'kode', 422)
              .having((e) => e.pesan, 'pesan', contains('nominal wajib lebih dari 0')),
        ),
      );
    });
  });
}
