import '../models/favorite_model.dart';
import '../models/studio_model.dart';
import 'local_database.dart';

/// CRUD Studio Favorit pada penyimpanan INTERNAL (Hive).
/// Key box = id otomatis (int) yang dibuat Hive saat `add`.
class FavoriteService {
  FavoriteService._();

  /// Entri milik akun yang sedang login sebagai (key, map).
  static List<MapEntry<int, Map<String, Object?>>> _milikku() {
    final uid = LocalDatabase.currentUserId;
    final hasil = <MapEntry<int, Map<String, Object?>>>[];
    for (final e in LocalDatabase.favorites.toMap().entries) {
      final m = Map<String, Object?>.from(e.value as Map);
      if (m['user_id'] == uid) hasil.add(MapEntry(e.key as int, m));
    }
    return hasil;
  }

  // ---------------- CREATE ----------------
  /// Menyimpan studio ke favorit. Jika sudah ada, tidak membuat duplikat (return 0).
  static Future<int> create(StudioModel s) async {
    if (_milikku().any((e) => e.value['studio_id'] == s.id)) return 0;
    final fav = FavoriteModel(
      userId: LocalDatabase.currentUserId,
      studioId: s.id,
      nama: s.nama,
      alamat: s.alamat,
      tagline: s.tagline ?? '',
      foto: s.foto,
      createdAt: DateTime.now().toIso8601String(),
    );
    return LocalDatabase.favorites.add(fav.toMap());
  }

  // ---------------- READ ----------------
  /// Semua favorit milik akun yang sedang login (terbaru di atas).
  static Future<List<FavoriteModel>> readAll() async {
    final list = _milikku().map((e) => FavoriteModel.fromMap({...e.value, 'id': e.key})).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static Future<bool> isFavorite(String studioId) async =>
      _milikku().any((e) => e.value['studio_id'] == studioId);

  // ---------------- UPDATE ----------------
  /// Mengubah catatan pribadi pada sebuah favorit.
  static Future<int> updateCatatan(int id, String catatan) async {
    final cur = LocalDatabase.favorites.get(id);
    if (cur == null) return 0;
    final m = Map<String, Object?>.from(cur as Map)..['catatan'] = catatan;
    await LocalDatabase.favorites.put(id, m);
    return 1;
  }

  // ---------------- DELETE ----------------
  static Future<int> delete(int id) async {
    await LocalDatabase.favorites.delete(id);
    return 1;
  }

  // ---------------- Tombol hati (create/delete sekaligus) ----------------
  /// Return true bila sekarang menjadi favorit, false bila baru saja dihapus.
  static Future<bool> toggle(StudioModel s) async {
    final ada = _milikku().where((e) => e.value['studio_id'] == s.id).toList();
    if (ada.isNotEmpty) {
      await delete(ada.first.key);
      return false;
    }
    await create(s);
    return true;
  }
}
