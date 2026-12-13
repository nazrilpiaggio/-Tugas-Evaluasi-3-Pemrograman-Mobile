import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// PENYIMPANAN INTERNAL (lokal di perangkat).
///
/// - Hive (NoSQL)       : box `favorites` dan `booking_history` (CRUD).
/// - SharedPreferences  : `device_id` untuk aturan single-device.
///
/// Hive menyimpan data sebagai file di folder aplikasi (mobile/desktop) atau
/// IndexedDB (web), sehingga data tetap ada setelah aplikasi ditutup.
class LocalDatabase {
  LocalDatabase._();

  static const favoritesBox = 'favorites';
  static const historyBox = 'booking_history';

  /// Dipanggil sekali di main() sebelum runApp.
  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(favoritesBox);
    await Hive.openBox(historyBox);
  }

  static Box get favorites => Hive.box(favoritesBox);
  static Box get history => Hive.box(historyBox);

  /// Data lokal dipisah per akun, supaya akun lain di perangkat yang sama tidak saling melihat.
  static String get currentUserId => Supabase.instance.client.auth.currentUser?.id ?? '';

  /// device_id untuk aturan single-device.
  static Future<String> deviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('device_id');
    if (id == null) {
      id = const Uuid().v4();
      await prefs.setString('device_id', id);
    }
    return id;
  }
}
