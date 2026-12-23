import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Kategori kondisi galat untuk penanganan UI yang spesifik (Sub-CPMK-2.2).
enum JenisGalat {
  tanpaKoneksi,
  tokenKedaluwarsa,
  kredensialSalah,
  validasi,
  tidakDitemukan,
  aksesDitolak,
  serverGagal,
  lainnya,
}

/// Representasi galat terstruktur dari jaringan maupun respons REST API FastAPI.
class ApiException implements Exception {
  final int? kode;
  final String pesan;
  final JenisGalat jenis;

  const ApiException(
    this.pesan, {
    this.kode,
    this.jenis = JenisGalat.lainnya,
  });

  bool get isTanpaKoneksi => jenis == JenisGalat.tanpaKoneksi;
  bool get isTokenKedaluwarsa => jenis == JenisGalat.tokenKedaluwarsa;
  bool get isServerGagal => jenis == JenisGalat.serverGagal;

  /// Menerjemahkan respons gagal dari FastAPI (`HTTPException`, validasi `422`,
  /// token kedaluwarsa `401`, maupun kegagalan server `5xx`).
  factory ApiException.dariRespons(
    http.Response res, {
    bool dariEndpointAuth = false,
  }) {
    final status = res.statusCode;
    String? detailPesan;

    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String && detail.trim().isNotEmpty) {
          detailPesan = detail.trim();
        } else if (detail is List && detail.isNotEmpty) {
          detailPesan = detail
              .map((e) {
                if (e is Map<String, dynamic> && e['msg'] is String) {
                  return (e['msg'] as String).replaceFirst('Value error, ', '');
                }
                return '$e';
              })
              .join('\n');
        }
      }
    } catch (_) {
      // Respons bukan JSON (misalnya HTML 502/503 dari reverse proxy).
    }

    if (status == 401) {
      if (dariEndpointAuth) {
        return ApiException(
          detailPesan ?? 'Email atau password salah.',
          kode: status,
          jenis: JenisGalat.kredensialSalah,
        );
      }
      return ApiException(
        detailPesan ??
            'Sesi Anda telah berakhir (token kedaluwarsa). Silakan login kembali.',
        kode: status,
        jenis: JenisGalat.tokenKedaluwarsa,
      );
    }

    if (status == 403) {
      return ApiException(
        detailPesan ?? 'Akses ditolak. Akun Anda tidak aktif atau tidak berizin.',
        kode: status,
        jenis: JenisGalat.aksesDitolak,
      );
    }

    if (status == 404) {
      return ApiException(
        detailPesan ?? 'Data yang diminta tidak ditemukan di server.',
        kode: status,
        jenis: JenisGalat.tidakDitemukan,
      );
    }

    if (status == 409 || status == 422 || status == 400) {
      return ApiException(
        detailPesan ?? 'Data yang dikirim tidak valid (kode $status).',
        kode: status,
        jenis: JenisGalat.validasi,
      );
    }

    if (status >= 500) {
      return ApiException(
        detailPesan ??
            'Layanan server mengalami gangguan (HTTP $status). Silakan coba lagi nanti.',
        kode: status,
        jenis: JenisGalat.serverGagal,
      );
    }

    return ApiException(
      detailPesan ?? 'Server membalas dengan kode $status.',
      kode: status,
      jenis: JenisGalat.lainnya,
    );
  }

  /// Menerjemahkan galat jaringan tingkat soket/timeout menjadi [ApiException].
  factory ApiException.dariError(Object error) {
    if (error is ApiException) return error;
    if (error is TimeoutException) {
      return const ApiException(
        'Waktu koneksi ke server habis (timeout). Periksa jaringan atau alamat API.',
        jenis: JenisGalat.tanpaKoneksi,
      );
    }
    if (error is SocketException || error is http.ClientException) {
      return const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet dan konfigurasi Base URL API.',
        jenis: JenisGalat.tanpaKoneksi,
      );
    }
    return ApiException(
      'Terjadi kesalahan tak terduga: $error',
      jenis: JenisGalat.lainnya,
    );
  }

  @override
  String toString() => pesan;
}
