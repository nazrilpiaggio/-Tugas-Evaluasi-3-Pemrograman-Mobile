import '../models/booking_history_model.dart';
import '../models/booking_model.dart';
import 'local_database.dart';

/// CRUD Riwayat Booking pada penyimpanan INTERNAL (Hive).
class BookingHistoryService {
  BookingHistoryService._();

  static List<MapEntry<int, Map<String, Object?>>> _milikku() {
    final uid = LocalDatabase.currentUserId;
    final hasil = <MapEntry<int, Map<String, Object?>>>[];
    for (final e in LocalDatabase.history.toMap().entries) {
      final m = Map<String, Object?>.from(e.value as Map);
      if (m['user_id'] == uid) hasil.add(MapEntry(e.key as int, m));
    }
    return hasil;
  }

  // ---------------- CREATE ----------------
  /// Menyimpan satu riwayat. Booking yang sama (user + booking_id) tidak diduplikasi (return 0).
  static Future<int> create(BookingHistoryModel h) async {
    if (_milikku().any((e) => e.value['booking_id'] == h.bookingId)) return 0;
    return LocalDatabase.history.add(h.toMap());
  }

  /// Menyalin booking dari server (Supabase) ke penyimpanan lokal.
  /// Return jumlah riwayat baru yang berhasil ditambahkan.
  static Future<int> importFromServer(List<BookingModel> bookings) async {
    final uid = LocalDatabase.currentUserId;
    var baru = 0;
    for (final b in bookings) {
      final r = await create(BookingHistoryModel.fromBooking(b, uid));
      if (r > 0) baru++;
    }
    return baru;
  }

  // ---------------- READ ----------------
  static Future<List<BookingHistoryModel>> readAll() async {
    final list = _milikku().map((e) => BookingHistoryModel.fromMap({...e.value, 'id': e.key})).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // ---------------- UPDATE ----------------
  /// Mengubah catatan pribadi pada sebuah riwayat.
  static Future<int> updateCatatan(int id, String catatan) async {
    final cur = LocalDatabase.history.get(id);
    if (cur == null) return 0;
    final m = Map<String, Object?>.from(cur as Map)..['catatan'] = catatan;
    await LocalDatabase.history.put(id, m);
    return 1;
  }

  // ---------------- DELETE ----------------
  static Future<int> delete(int id) async {
    await LocalDatabase.history.delete(id);
    return 1;
  }

  static Future<int> deleteAll() async {
    final keys = _milikku().map((e) => e.key).toList();
    await LocalDatabase.history.deleteAll(keys);
    return keys.length;
  }
}
