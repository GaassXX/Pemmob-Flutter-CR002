import 'package:get/get.dart';

import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../services/api_exception.dart';
import '../utils/format.dart';
import 'laporan_controller.dart';

/// Controller GetX untuk mengambil, memfilter, menambah, mengubah,
/// dan menghapus data kegiatan/transaksi dari REST API TabungKu Cloud.
class KegiatanController extends GetxController {
  final KegiatanRepository _repo;

  KegiatanController({required KegiatanRepository repository})
      : _repo = repository;

  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final RxList<Kegiatan> daftarKegiatan = <Kegiatan>[].obs;
  final Rx<Ringkasan> ringkasan = Ringkasan.kosong.obs;
  final Rxn<Tipe> filterTipe = Rxn<Tipe>();
  final RxString kataKunci = ''.obs;

  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final Rxn<ApiException> galat = Rxn<ApiException>();

  @override
  void onInit() {
    super.onInit();
    muatData();
  }

  /// Mengambil daftar kegiatan dan ringkasan harian secara paralel (`Future.wait`).
  Future<void> muatData({bool tampilkanLoading = true}) async {
    if (tampilkanLoading) {
      isLoading.value = true;
    }
    galat.value = null;

    final tanggalStr = fmtTanggal(selectedDate.value);
    try {
      final hasil = await Future.wait([
        _repo.pada(
          tanggalStr,
          q: kataKunci.value.trim().isEmpty ? null : kataKunci.value.trim(),
          tipe: filterTipe.value,
        ),
        _repo.ringkasan(tanggalStr),
      ]);
      daftarKegiatan.assignAll(hasil[0] as List<Kegiatan>);
      ringkasan.value = hasil[1] as Ringkasan;
    } catch (e) {
      final err = ApiException.dariError(e);
      if (!err.isTokenKedaluwarsa) {
        galat.value = err;
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> gantiTanggal(DateTime baru) async {
    selectedDate.value = baru;
    await muatData();
  }

  Future<void> setFilterTipe(Tipe? tipe) async {
    filterTipe.value = tipe;
    await muatData();
  }

  Future<void> setKataKunci(String q) async {
    kataKunci.value = q;
    await muatData();
  }

  /// Menyimpan kegiatan baru (`POST /kegiatan`) atau perubahan (`PUT /kegiatan/{id}`).
  /// Melempar [ApiException] bila gagal agar halaman form tetap terbuka.
  Future<Kegiatan> simpanKegiatan(
    Kegiatan kegiatan, {
    required bool isBaru,
  }) async {
    isSubmitting.value = true;
    try {
      final tersimpan = isBaru
          ? await _repo.tambah(kegiatan)
          : await _repo.ubah(kegiatan);
      await muatData(tampilkanLoading: false);
      _segarkanLaporanBilaAda();
      return tersimpan;
    } catch (e) {
      throw ApiException.dariError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  /// Mengubah status selesai (`PATCH /kegiatan/{id}`).
  Future<void> toggleSelesai(Kegiatan k) async {
    try {
      await _repo.setSelesai(k, !k.selesai);
      await muatData(tampilkanLoading: false);
      _segarkanLaporanBilaAda();
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  /// Menghapus kegiatan (`DELETE /kegiatan/{id}`).
  Future<void> hapusKegiatan(int id) async {
    try {
      await _repo.hapus(id);
      await muatData(tampilkanLoading: false);
      _segarkanLaporanBilaAda();
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  void _segarkanLaporanBilaAda() {
    if (Get.isRegistered<LaporanController>()) {
      Get.find<LaporanController>().muatLaporan(tampilkanLoading: false);
    }
  }
}
