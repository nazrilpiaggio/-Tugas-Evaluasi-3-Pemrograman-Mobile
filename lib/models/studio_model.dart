class PackageModel {
  final String id, studioId, nama, benefit;
  final int durasi, kuota;
  final double harga, hargaTambahan;
  PackageModel({required this.id, required this.studioId, required this.nama, required this.benefit,
      required this.durasi, required this.kuota, required this.harga, required this.hargaTambahan});
  factory PackageModel.fromMap(Map<String, dynamic> m) => PackageModel(
      id: m['package_id'], studioId: m['studio_id'], nama: m['nama_paket'], benefit: m['benefit'] ?? '',
      durasi: (m['durasi'] as num).toInt(), kuota: (m['kuota_foto'] as num).toInt(),
      harga: (m['harga'] as num).toDouble(), hargaTambahan: (m['harga_foto_tambahan'] as num).toDouble());
}

class StudioModel {
  final String id, nama, alamat, deskripsi, status;
  final String? foto, tagline;
  final int? minOrang, maxOrang;
  final List<String> fasilitas, properti, ketentuanGantiBaju;
  final List<PackageModel> packages;
  StudioModel({required this.id, required this.nama, required this.alamat, required this.deskripsi,
      required this.status, this.foto, this.tagline, this.minOrang, this.maxOrang,
      this.fasilitas = const [], this.properti = const [], this.ketentuanGantiBaju = const [],
      this.packages = const []});

  /// Teks badge pada kartu, mis. "2–4 org". Null jika data belum diisi.
  String? get kapasitas => (minOrang == null || maxOrang == null) ? null : '$minOrang–$maxOrang org';
  factory StudioModel.fromMap(Map<String, dynamic> m) => StudioModel(
      id: m['studio_id'], nama: m['nama_studio'], alamat: m['alamat'] ?? '', deskripsi: m['deskripsi'] ?? '',
      status: m['status'] ?? 'active', foto: m['foto_studio'], tagline: m['tagline'],
      minOrang: (m['min_orang'] as num?)?.toInt(), maxOrang: (m['max_orang'] as num?)?.toInt(),
      fasilitas: _list(m['fasilitas']), properti: _list(m['properti']),
      ketentuanGantiBaju: _list(m['ketentuan_ganti_baju']),
      packages: ((m['packages'] ?? []) as List).map((e) => PackageModel.fromMap(e)).toList());

  static List<String> _list(dynamic v) => v is List ? v.map((e) => '$e').toList() : const [];
}
