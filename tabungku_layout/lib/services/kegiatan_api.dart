import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../controllers/settings_controller.dart';
import '../models/kegiatan.dart';
import 'api_exception.dart';

/// Klien HTTP CRUD untuk endpoint `/kegiatan` milik backend TabungKu Cloud.
class KegiatanApi {
  final http.Client _client;
  final String Function() _baseUrl;

  KegiatanApi({
    http.Client? client,
    String Function()? baseUrlReader,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrlReader ??
            (() => Get.isRegistered<SettingsController>()
                ? Get.find<SettingsController>().apiUrl.value
                : apiUrlBawaan);

  static const _json = {'Content-Type': 'application/json'};

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${_baseUrl()}$path').replace(queryParameters: query);

  http.Response _cek(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    return res;
  }

  Future<List<Kegiatan>> daftar({
    String? tanggal,
    Tipe? tipe,
    bool? selesai,
    String? q,
    String? urut,
  }) async {
    try {
      final query = <String, String>{
        if (tanggal != null) 'tanggal': tanggal,
        if (tipe != null) 'tipe': tipe.name,
        if (selesai != null) 'selesai': '$selesai',
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (urut != null) 'urut': urut,
      };
      final res = _cek(
        await _client
            .get(_uri('/kegiatan', query.isEmpty ? null : query))
            .timeout(batasWaktu),
      );
      final data = jsonDecode(res.body) as List<dynamic>;
      return data
          .map((e) => Kegiatan.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  Future<Kegiatan> tambah(Kegiatan k) async {
    try {
      final res = _cek(
        await _client
            .post(
              _uri('/kegiatan'),
              headers: _json,
              body: jsonEncode(k.toJson()),
            )
            .timeout(batasWaktu),
      );
      return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  Future<Kegiatan> ubah(Kegiatan k) async {
    try {
      final res = _cek(
        await _client
            .put(
              _uri('/kegiatan/${k.id}'),
              headers: _json,
              body: jsonEncode(k.toJson()),
            )
            .timeout(batasWaktu),
      );
      return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  Future<Kegiatan> setSelesai(int id, bool selesai) async {
    try {
      final res = _cek(
        await _client
            .patch(
              _uri('/kegiatan/$id'),
              headers: _json,
              body: jsonEncode({'selesai': selesai}),
            )
            .timeout(batasWaktu),
      );
      return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  Future<void> hapus(int id) async {
    try {
      _cek(await _client.delete(_uri('/kegiatan/$id')).timeout(batasWaktu));
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }
}
