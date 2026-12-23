import '../models/kegiatan.dart';
import '../services/kegiatan_api.dart';
import '../services/laporan_api.dart';

/// Kontrak sumber data kegiatan & laporan (Repository Pattern - Pertemuan 11).
abstract class KegiatanRepository {
  Future<List<Kegiatan>> pada(String tanggal, {String? q, Tipe? tipe});
  Future<Ringkasan> ringkasan(String tanggal);
  Future<LaporanHarian> laporanHarian(String tanggal);
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  );
  Future<Kegiatan> tambah(Kegiatan k);
  Future<Kegiatan> ubah(Kegiatan k);
  Future<Kegiatan> setSelesai(Kegiatan k, bool selesai);
  Future<void> hapus(int id);
}

/// Implementasi repository yang terhubung ke REST API TabungKu Cloud.
class ApiKegiatanRepository implements KegiatanRepository {
  final KegiatanApi _kegiatanApi;
  final LaporanApi _laporanApi;

  ApiKegiatanRepository({
    required KegiatanApi kegiatanApi,
    required LaporanApi laporanApi,
  })  : _kegiatanApi = kegiatanApi,
        _laporanApi = laporanApi;

  @override
  Future<List<Kegiatan>> pada(String tanggal, {String? q, Tipe? tipe}) =>
      _kegiatanApi.daftar(tanggal: tanggal, q: q, tipe: tipe);

  @override
  Future<Ringkasan> ringkasan(String tanggal) async =>
      (await _laporanApi.harian(tanggal)).ringkasan;

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) =>
      _laporanApi.harian(tanggal);

  @override
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) =>
      _laporanApi.rentang(mulai, sampai);

  @override
  Future<Kegiatan> tambah(Kegiatan k) => _kegiatanApi.tambah(k);

  @override
  Future<Kegiatan> ubah(Kegiatan k) => _kegiatanApi.ubah(k);

  @override
  Future<Kegiatan> setSelesai(Kegiatan k, bool selesai) =>
      _kegiatanApi.setSelesai(k.id!, selesai);

  @override
  Future<void> hapus(int id) => _kegiatanApi.hapus(id);
}
