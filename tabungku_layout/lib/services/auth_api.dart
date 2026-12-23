import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../controllers/settings_controller.dart';
import '../models/pengguna.dart';
import 'api_exception.dart';

/// Klien HTTP untuk endpoint autentikasi dan profil pengguna (`/auth/*`, `/users/me`).
class AuthApi {
  final http.Client _client;
  final String Function() _baseUrl;

  AuthApi({
    http.Client? client,
    String Function()? baseUrlReader,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrlReader ??
            (() => Get.isRegistered<SettingsController>()
                ? Get.find<SettingsController>().apiUrl.value
                : apiUrlBawaan);

  Uri _uri(String path) => Uri.parse('${_baseUrl()}$path');

  /// Mendaftarkan pengguna baru (`POST /auth/register`).
  Future<Pengguna> daftar({
    required String nama,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client
          .post(
            _uri('/auth/register'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'nama': nama.trim(),
              'email': email.trim().toLowerCase(),
              'password': password,
            }),
          )
          .timeout(batasWaktu);

      if (res.statusCode != 201) {
        throw ApiException.dariRespons(res, dariEndpointAuth: true);
      }
      return Pengguna.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  /// Login OAuth2 form-urlencoded (`POST /auth/login`) dan mengembalikan JWT access token.
  Future<String> loginToken({
    required String email,
    required String password,
  }) async {
    try {
      // Map<String, String> pada http.post otomatis mengirim application/x-www-form-urlencoded.
      final res = await _client
          .post(
            _uri('/auth/login'),
            body: {
              'username': email.trim().toLowerCase(),
              'password': password,
            },
          )
          .timeout(batasWaktu);

      if (res.statusCode != 200) {
        throw ApiException.dariRespons(res, dariEndpointAuth: true);
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      return body['access_token'] as String;
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  /// Mengambil profil pengguna yang sedang login (`GET /users/me`).
  Future<Pengguna> profil({String? tokenOverride}) async {
    try {
      final headers = <String, String>{
        if (tokenOverride != null) 'Authorization': 'Bearer $tokenOverride',
      };
      final res = await _client
          .get(
            _uri('/users/me'),
            headers: headers.isEmpty ? null : headers,
          )
          .timeout(batasWaktu);

      if (res.statusCode != 200) {
        throw ApiException.dariRespons(res);
      }
      return Pengguna.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  /// Memperbarui target tabungan harian di akun pengguna (`PATCH /users/me`).
  Future<Pengguna> ubahTarget(int targetHarian) async {
    try {
      final res = await _client
          .patch(
            _uri('/users/me'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'target_harian': targetHarian}),
          )
          .timeout(batasWaktu);

      if (res.statusCode != 200) {
        throw ApiException.dariRespons(res);
      }
      return Pengguna.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }
}
