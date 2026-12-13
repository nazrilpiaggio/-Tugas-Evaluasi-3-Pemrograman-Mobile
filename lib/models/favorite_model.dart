/// Satu baris tabel `favorites` (SQLite lokal).
class FavoriteModel {
  final int? id;
  final String userId, studioId, nama, alamat, tagline, catatan, createdAt;
  final String? foto;

  const FavoriteModel({
    this.id,
    required this.userId,
    required this.studioId,
    required this.nama,
    this.alamat = '',
    this.tagline = '',
    this.foto,
    this.catatan = '',
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'studio_id': studioId,
        'nama': nama,
        'alamat': alamat,
        'tagline': tagline,
        'foto': foto,
        'catatan': catatan,
        'created_at': createdAt,
      };

  factory FavoriteModel.fromMap(Map<String, Object?> m) => FavoriteModel(
        id: m['id'] as int?,
        userId: m['user_id'] as String,
        studioId: m['studio_id'] as String,
        nama: m['nama'] as String,
        alamat: (m['alamat'] as String?) ?? '',
        tagline: (m['tagline'] as String?) ?? '',
        foto: m['foto'] as String?,
        catatan: (m['catatan'] as String?) ?? '',
        createdAt: m['created_at'] as String,
      );
}
