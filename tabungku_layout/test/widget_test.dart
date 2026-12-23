import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabungku_layout/main.dart';
import 'package:tabungku_layout/routes/app_pages.dart';
import 'package:tabungku_layout/services/token_storage.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'Alur end-to-end: Login -> Tampil Ringkasan & Data API -> Tambah Data Baru',
    (WidgetTester tester) async {
      final daftarServer = <Map<String, dynamic>>[
        {
          'id': 1,
          'judul': 'Menabung Rutin Bulanan',
          'tanggal': '2026-11-14',
          'selesai': true,
          'tipe': 'pemasukan',
          'nominal': 500000,
          'kategori': '-',
        },
      ];

      final mockClient = MockClient((req) async {
        if (req.url.path == '/auth/login' && req.method == 'POST') {
          return http.Response(
            jsonEncode({
              'access_token': 'jwt_demo_token',
              'token_type': 'bearer',
            }),
            200,
          );
        }
        if (req.url.path == '/users/me') {
          return http.Response(
            jsonEncode({
              'id': 1,
              'nama': 'Rizqi Bagas Wicaksono',
              'email': 'rizqi@tabungku.id',
              'target_harian': 500000,
            }),
            200,
          );
        }
        if (req.url.path == '/kegiatan' && req.method == 'GET') {
          return http.Response(jsonEncode(daftarServer), 200);
        }
        if (req.url.path == '/kegiatan' && req.method == 'POST') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final baru = {
            'id': daftarServer.length + 1,
            ...body,
          };
          daftarServer.insert(0, baru);
          return http.Response(jsonEncode(baru), 201);
        }
        if (req.url.path == '/laporan/harian') {
          final masuk = daftarServer
              .where((e) => e['tipe'] == 'pemasukan')
              .fold<int>(0, (s, e) => s + (e['nominal'] as int));
          final keluar = daftarServer
              .where((e) => e['tipe'] == 'pengeluaran')
              .fold<int>(0, (s, e) => s + (e['nominal'] as int));
          return http.Response(
            jsonEncode({
              'tanggal': '2026-11-14',
              'jumlah_kegiatan': daftarServer.length,
              'selesai': 1,
              'pemasukan': masuk,
              'pengeluaran': keluar,
              'tabungan': masuk - keluar,
              'per_kategori': [],
            }),
            200,
          );
        }
        if (req.url.path == '/laporan/rentang') {
          return http.Response(jsonEncode([]), 200);
        }
        return http.Response('Not Found', 404);
      });

      await inisialisasiDependensi(
        tokenStorage: MemoryTokenStorage(),
        rawHttpClient: mockClient,
      );

      await tester.pumpWidget(const TabungKuApp());
      await tester.pumpAndSettle();

      // 1. Halaman awal adalah LoginPage karena belum ada token.
      expect(find.text('Masuk ke Akun'), findsOneWidget);

      // 2. Isi email & password lalu tekan Masuk.
      await tester.enterText(
        find.byKey(const Key('input_email')),
        'rizqi@tabungku.id',
      );
      await tester.enterText(
        find.byKey(const Key('input_password')),
        'rahasia123',
      );
      await tester.ensureVisible(find.byKey(const Key('tombol_masuk')));
      await tester.tap(find.byKey(const Key('tombol_masuk')));
      await tester.pumpAndSettle();

      // 3. Navigasi GetX berpindah ke halaman utama dan menampilkan data dari API.
      expect(find.text('Ringkasan Tabungan'), findsOneWidget);
      expect(find.text('Menabung Rutin Bulanan'), findsOneWidget);

      // 4. Tekan FAB "Tambah Data" -> isi form -> Simpan ke API.
      await tester.tap(find.byKey(const Key('fab_tambah_kegiatan')));
      await tester.pumpAndSettle();

      expect(find.text('Tambah Catatan Baru'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('input_judul_kegiatan')),
        'Menabung Beasiswa Kuliah',
      );
      await tester.enterText(
        find.byKey(const Key('input_nominal_kegiatan')),
        '250000',
      );
      await tester.ensureVisible(
        find.byKey(const Key('tombol_simpan_kegiatan')),
      );
      await tester.tap(find.byKey(const Key('tombol_simpan_kegiatan')));
      await tester.pumpAndSettle();

      // 5. Kembali ke Beranda dan item baru tampil secara reaktif (Obx).
      expect(find.text('Menabung Beasiswa Kuliah'), findsOneWidget);
    },
  );

  testWidgets(
    'Skenario Galat UI: Tanpa koneksi menampilkan tombol Coba Lagi & Token 401 memicu Auto-Logout',
    (WidgetTester tester) async {
      var modeServer = 'offline'; // offline -> ok -> expired401

      final mockClient = MockClient((req) async {
        if (modeServer == 'offline') {
          throw const SocketException('Network unreachable');
        }
        if (modeServer == 'expired401') {
          return http.Response(
            jsonEncode({'detail': 'Token tidak valid atau sudah kedaluwarsa'}),
            401,
          );
        }
        if (req.url.path == '/kegiatan') {
          return http.Response(jsonEncode([]), 200);
        }
        if (req.url.path == '/laporan/harian') {
          return http.Response(
            jsonEncode({
              'tanggal': '2026-11-14',
              'jumlah_kegiatan': 0,
              'selesai': 0,
              'pemasukan': 0,
              'pengeluaran': 0,
              'tabungan': 0,
              'per_kategori': [],
            }),
            200,
          );
        }
        if (req.url.path == '/laporan/rentang') {
          return http.Response(jsonEncode([]), 200);
        }
        return http.Response('OK', 200);
      });

      final storage = MemoryTokenStorage();
      await storage.tulis('access_token', 'token_awal_valid');
      await storage.tulis(
        'profil_pengguna',
        jsonEncode({
          'id': 1,
          'nama': 'Rizqi Bagas',
          'email': 'rizqi@tabungku.id',
          'target_harian': 50000,
        }),
      );

      await inisialisasiDependensi(
        tokenStorage: storage,
        rawHttpClient: mockClient,
      );

      await tester.pumpWidget(const TabungKuApp());
      await tester.pumpAndSettle();

      // Saat offline, GalatView tampil beserta tombol "Coba Lagi".
      expect(find.text('Tidak Dapat Terhubung ke Server'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      // Saat koneksi pulih dan menekan "Coba Lagi", halaman menampilkan konten normal.
      modeServer = 'ok';
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Belum ada catatan'), findsOneWidget);

      // Saat token kedaluwarsa (401) terjadi ketika menyegarkan data, aplikasi auto-logout ke LoginPage.
      modeServer = 'expired401';
      await tester.tap(find.byTooltip('Segarkan data'));
      await tester.pumpAndSettle();

      expect(find.text('Masuk ke Akun'), findsOneWidget);
      expect(
        find.textContaining('Sesi Anda telah berakhir'),
        findsOneWidget,
      );
    },
  );
}
