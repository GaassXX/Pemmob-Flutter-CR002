import 'dart:convert';

import 'package:get/get.dart';

import '../models/pengguna.dart';
import '../routes/app_routes.dart';
import '../services/api_exception.dart';
import '../services/auth_api.dart';
import '../services/token_storage.dart';
import 'kegiatan_controller.dart';
import 'laporan_controller.dart';
import 'settings_controller.dart';
import 'shell_controller.dart';

/// Controller GetX untuk mengelola sesi autentikasi JWT, penyimpanan token aman,
/// login, registrasi, logout, dan penanganan sesi/token kedaluwarsa (401).
class AuthController extends GetxController {
  static const _kunciToken = 'access_token';
  static const _kunciProfil = 'profil_pengguna';

  final TokenStorage _storage;
  late AuthApi _authApi;

  String? _accessToken;
  bool _sedangMenangani401 = false;

  final Rxn<Pengguna> currentUser = Rxn<Pengguna>();
  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnString sessionNotice = RxnString();

  AuthController({
    required TokenStorage storage,
    AuthApi? authApi,
  }) : _storage = storage {
    if (authApi != null) {
      _authApi = authApi;
    }
  }

  set authApi(AuthApi api) => _authApi = api;

  String? get accessToken => _accessToken;
  bool get isLoggedIn => _accessToken != null && currentUser.value != null;

  /// Memulihkan token JWT & profil dari [TokenStorage] saat aplikasi pertama dibuka.
  Future<void> restoreSession() async {
    final token = await _storage.baca(_kunciToken);
    final profilJson = await _storage.baca(_kunciProfil);
    if (token != null && token.isNotEmpty && profilJson != null) {
      try {
        final profil =
            Pengguna.fromJson(jsonDecode(profilJson) as Map<String, dynamic>);
        _accessToken = token;
        currentUser.value = profil;
        _sinkronkanTargetPengaturan(profil.targetHarian);
      } catch (_) {
        await _storage.hapusSemua();
        _accessToken = null;
        currentUser.value = null;
      }
    }
  }

  void _sinkronkanTargetPengaturan(int target) {
    if (Get.isRegistered<SettingsController>()) {
      Get.find<SettingsController>().simpanTargetLokal(target);
    }
  }

  Future<void> _simpanSesi(String token, Pengguna profil) async {
    _accessToken = token;
    currentUser.value = profil;
    await _storage.tulis(_kunciToken, token);
    await _storage.tulis(_kunciProfil, jsonEncode(profil.toJson()));
    _sinkronkanTargetPengaturan(profil.targetHarian);
  }

  void bersihkanPesan() {
    errorMessage.value = null;
  }

  /// Login ke endpoint `POST /auth/login` lalu memuat profil `GET /users/me`.
  Future<bool> login({
    required String email,
    required String password,
    bool navigate = true,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    sessionNotice.value = null;
    try {
      final token = await _authApi.loginToken(
        email: email,
        password: password,
      );
      final profil = await _authApi.profil(tokenOverride: token);
      await _simpanSesi(token, profil);
      if (navigate && Get.key.currentState != null) {
        Get.offAllNamed(Routes.home);
      }
      return true;
    } catch (e) {
      final err = ApiException.dariError(e);
      errorMessage.value = err.pesan;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Mendaftarkan akun baru `POST /auth/register` lalu otomatis login.
  Future<bool> register({
    required String nama,
    required String email,
    required String password,
    bool navigate = true,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    sessionNotice.value = null;
    try {
      await _authApi.daftar(nama: nama, email: email, password: password);
      final token = await _authApi.loginToken(
        email: email,
        password: password,
      );
      final profil = await _authApi.profil(tokenOverride: token);
      await _simpanSesi(token, profil);
      if (navigate && Get.key.currentState != null) {
        Get.offAllNamed(Routes.home);
      }
      return true;
    } catch (e) {
      final err = ApiException.dariError(e);
      errorMessage.value = err.pesan;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Menghapus token & sesi pengguna secara bersih, lalu mengarahkan ke halaman Login.
  Future<void> logout({bool navigate = true}) async {
    _accessToken = null;
    currentUser.value = null;
    errorMessage.value = null;
    await _storage.hapusSemua();
    _bersihkanControllerHalaman();
    if (navigate && Get.key.currentState != null) {
      Get.offAllNamed(Routes.login);
    }
  }

  /// Dipanggil otomatis oleh [ApiClient] saat server membalas `401 Unauthorized`
  /// pada endpoint terproteksi (token kedaluwarsa / tidak valid).
  Future<void> handleSessionExpired() async {
    if (_sedangMenangani401 || _accessToken == null) return;
    _sedangMenangani401 = true;
    try {
      _accessToken = null;
      currentUser.value = null;
      await _storage.hapusSemua();
      sessionNotice.value =
          'Sesi Anda telah berakhir (token kedaluwarsa atau tidak valid). Silakan login kembali.';
      _bersihkanControllerHalaman();
      if (Get.key.currentState != null) {
        Get.offAllNamed(Routes.login);
      }
    } finally {
      _sedangMenangani401 = false;
    }
  }

  /// Mengganti token di memori & storage dengan token tidak valid untuk menguji
  /// skenario galat `401 Token Kedaluwarsa -> Auto-Logout` secara langsung terhadap API.
  Future<void> simulasikanTokenKedaluwarsa() async {
    const tokenRusak = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIwIiwiZXhwIjoxfQ.expired';
    _accessToken = tokenRusak;
    await _storage.tulis(_kunciToken, tokenRusak);
  }

  /// Menyimpan target tabungan harian ke akun pengguna di server (`PATCH /users/me`).
  Future<void> ubahTargetHarian(int nilaiBaru) async {
    final lama = currentUser.value?.targetHarian ??
        (Get.isRegistered<SettingsController>()
            ? Get.find<SettingsController>().targetHarian.value
            : 50000);
    _sinkronkanTargetPengaturan(nilaiBaru);
    try {
      final diperbarui = await _authApi.ubahTarget(nilaiBaru);
      currentUser.value = diperbarui;
      await _storage.tulis(_kunciProfil, jsonEncode(diperbarui.toJson()));
    } catch (e) {
      _sinkronkanTargetPengaturan(lama);
      throw ApiException.dariError(e);
    }
  }

  void _bersihkanControllerHalaman() {
    if (Get.isRegistered<KegiatanController>()) {
      Get.delete<KegiatanController>(force: true);
    }
    if (Get.isRegistered<LaporanController>()) {
      Get.delete<LaporanController>(force: true);
    }
    if (Get.isRegistered<ShellController>()) {
      Get.delete<ShellController>(force: true);
    }
  }
}
