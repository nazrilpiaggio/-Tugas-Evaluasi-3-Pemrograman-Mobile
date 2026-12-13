// Nama file dipertahankan sesuai struktur proyek, tetapi backend yang dipakai
// adalah Supabase (PostgreSQL) sesuai proposal. Boleh di-rename ke db_service.dart.
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_constants.dart';
import '../models/booking_model.dart';
import '../models/payment_model.dart';
import '../models/photo_model.dart';
import '../models/studio_model.dart';
import '../models/user_model.dart';

class DbService {
  static final _c = Supabase.instance.client;
  static String get uid => _c.auth.currentUser!.id;
  static const _bookingSelect =
      '*, studios(nama_studio,foto_studio), packages(nama_paket,kuota_foto,harga_foto_tambahan), users!bookings_user_id_fkey(nama,email), payments(*)';

  static Future<UserModel?> profile() async {
    final u = _c.auth.currentUser;
    if (u == null) return null;
    final r = await _c.from('users').select().eq('user_id', u.id).maybeSingle();
    return r == null ? null : UserModel.fromMap(r);
  }

  // ---- Studio & paket ----
  static Future<List<StudioModel>> studios({bool onlyActive = true}) async {
    var q = _c.from('studios').select('*, packages(*)');
    if (onlyActive) q = q.eq('status', 'active');
    final r = await q.order('nama_studio');
    return (r as List).map((e) => StudioModel.fromMap(e)).toList();
  }

  static Future<void> saveStudio({String? studioId, required Map<String, dynamic> studio,
      String? packageId, required Map<String, dynamic> package}) async {
    String sid = studioId ?? '';
    if (studioId == null) {
      final r = await _c.from('studios').insert(studio).select().single();
      sid = r['studio_id'];
    } else {
      await _c.from('studios').update(studio).eq('studio_id', studioId);
    }
    if (packageId == null) {
      await _c.from('packages').insert({...package, 'studio_id': sid});
    } else {
      await _c.from('packages').update(package).eq('package_id', packageId);
    }
  }

  /// Simpan studio beserta daftar tier harga (satu tier = satu baris di tabel packages).
  static Future<void> simpanStudio({String? studioId, required Map<String, dynamic> studio,
      required List<Map<String, dynamic>> paket, required List<String> hapusPaket}) async {
    String sid = studioId ?? '';
    if (studioId == null) {
      final r = await _c.from('studios').insert(studio).select().single();
      sid = r['studio_id'];
    } else {
      final r = await _c.from('studios').update(studio).eq('studio_id', studioId).select();
      if ((r as List).isEmpty) throw 'Studio tidak berubah. Pastikan akun ini berperan admin.';
    }
    for (final id in hapusPaket) {
      try {
        await _c.from('packages').delete().eq('package_id', id);
      } catch (e) {
        throw 'Tier harga sudah dipakai booking, jadi tidak bisa dihapus.';
      }
    }
    for (final p in paket) {
      final id = p['package_id'];
      final data = Map<String, dynamic>.from(p)..remove('package_id');
      if (id == null) {
        await _c.from('packages').insert({...data, 'studio_id': sid});
      } else {
        await _c.from('packages').update(data).eq('package_id', id);
      }
    }
  }

  // ---- Jadwal & booking ----
  static Future<Set<String>> bookedTimes(String studioId, String tanggal) async {
    // RPC security definer: customer boleh tahu jam terpakai tanpa melihat booking orang lain
    final r = await _c.rpc('booked_slots', params: {'p_studio': studioId, 'p_tanggal': tanggal});
    final terpakai = (r as List).map((e) => (e['waktu'] as String).substring(0, 5)).toSet();
    // jam yang ditutup admin juga tidak boleh dipilih customer
    final tutup = await closedSlots(studioId, tanggal);
    return {...terpakai, ...tutup};
  }

  static Future<String> createBooking({required String studioId, required String packageId,
      required int jumlah, required String tanggal, required String waktu, required double total}) async {
    final r = await _c.from('bookings').insert({
      'user_id': uid, 'studio_id': studioId, 'package_id': packageId, 'jumlah_orang': jumlah,
      'tanggal': tanggal, 'waktu': waktu, 'total_harga': total, 'status_booking': 'pending',
    }).select().single();
    return r['booking_id'];
  }

  static Future<List<BookingModel>> myBookings() async {
    final r = await _c.from('bookings').select(_bookingSelect).eq('user_id', uid).order('tanggal', ascending: false);
    return (r as List).map((e) => BookingModel.fromMap(e)).toList();
  }

  static Future<List<BookingModel>> allBookings() async {
    final r = await _c.from('bookings').select(_bookingSelect).order('tanggal', ascending: false);
    return (r as List).map((e) => BookingModel.fromMap(e)).toList();
  }

  static Future<BookingModel> booking(String id) async =>
      BookingModel.fromMap(await _c.from('bookings').select(_bookingSelect).eq('booking_id', id).single());

  static Future<void> setBookingStatus(String id, String status) async {
    final r = await _c.from('bookings').update({'status_booking': status}).eq('booking_id', id).select();
    if ((r as List).isEmpty) throw 'Status booking tidak berubah. Pastikan akun ini berperan admin.';
  }

  // ---- Kelola jadwal (admin) ----
  /// jam -> nama customer, untuk slot yang sudah dibooking
  static Future<Map<String, String>> adminBookedSlots(String studioId, String tanggal) async {
    final r = await _c.from('bookings').select('waktu, users!bookings_user_id_fkey(nama)')
        .eq('studio_id', studioId).eq('tanggal', tanggal).neq('status_booking', 'cancelled');
    return {
      for (final e in (r as List)) (e['waktu'] as String).substring(0, 5): ((e['users']?['nama']) ?? '-') as String
    };
  }

  /// slot yang ditutup manual oleh admin (di tabel schedules disimpan dengan status 'dibooking',
  /// karena constraint tabelnya hanya menerima 'tersedia' dan 'dibooking')
  static Future<Set<String>> closedSlots(String studioId, String tanggal) async {
    final r = await _c.from('schedules').select('waktu_mulai')
        .eq('studio_id', studioId).eq('tanggal', tanggal).eq('status', 'dibooking');
    return (r as List).map((e) => (e['waktu_mulai'] as String).substring(0, 5)).toSet();
  }

  static Future<void> setSlotClosed(String studioId, String tanggal, String waktu, bool closed) async {
    if (closed) {
      final h = int.parse(waktu.substring(0, 2));
      await _c.from('schedules').insert({
        'studio_id': studioId, 'tanggal': tanggal, 'waktu_mulai': waktu,
        'waktu_selesai': '${(h + 1).toString().padLeft(2, '0')}:00', 'status': 'dibooking',
      });
    } else {
      await _c.from('schedules').delete().eq('studio_id', studioId).eq('tanggal', tanggal)
          .eq('waktu_mulai', waktu).eq('status', 'dibooking');
    }
  }

  // ---- Pembayaran ----
  static Future<void> addPayment({required String bookingId, required String type,
      required double amount, required String method, required String proofPath}) =>
      _c.from('payments').insert({
        'booking_id': bookingId, 'type': type, 'amount': amount, 'method': method,
        'proof_url': proofPath, 'status': 'pending', 'paid_at': DateTime.now().toIso8601String(),
      });

  static Future<void> verifyPayment(PaymentModel p, bool ok) async {
    final r = await _c.from('payments').update({'status': ok ? 'verified' : 'rejected', 'verified_by': uid})
        .eq('payment_id', p.id).select();
    if ((r as List).isEmpty) throw 'Pembayaran tidak berubah. Pastikan akun ini berperan admin.';
    if (ok && p.type == 'dp') await setBookingStatus(p.bookingId, 'confirmed');
  }

  static Future<List<PaymentModel>> verifiedPaymentsSince(DateTime d) async {
    final r = await _c.from('payments').select().eq('status', 'verified').gte('paid_at', d.toUtc().toIso8601String());
    return (r as List).map((e) => PaymentModel.fromMap(e)).toList();
  }

  /// Total harga foto tambahan yang dipilih customer pada rentang tanggal tertentu
  static Future<double> fotoTambahanTotal(DateTime dari, DateTime sampai) async {
    final r = await _c.from('photo_selections').select('amount').eq('type', 'tambahan')
        .gte('selected_at', dari.toUtc().toIso8601String()).lt('selected_at', sampai.toUtc().toIso8601String());
    return (r as List).fold<double>(0.0, (a, e) => a + (e['amount'] as num).toDouble());
  }

  // ---- Foto ----
  static Future<List<PhotoModel>> photos(String bookingId) async {
    final r = await _c.from('photos').select().eq('booking_id', bookingId).order('uploaded_at');
    return (r as List).map((e) => PhotoModel.fromMap(e)).toList();
  }

  static Future<Set<String>> bookingIdsWithPhotos() async {
    final r = await _c.from('photos').select('booking_id');
    return (r as List).map((e) => e['booking_id'] as String).toSet();
  }

  static Future<void> addPhoto(String bookingId, String path) => _c.from('photos').insert({
        'booking_id': bookingId, 'file_url': path, 'status': 'active',
        'expired_at': DateTime.now().add(const Duration(days: AppConstants.photoValidDays)).toIso8601String(),
      });

  static Future<List<String>> selectedPhotoIds(String bookingId) async {
    final r = await _c.from('photo_selections').select('photo_id').eq('booking_id', bookingId).order('selected_at');
    return (r as List).map((e) => e['photo_id'] as String).toList();
  }

  /// [ids] berurutan: foto ke-1..kuota = gratis, sisanya tambahan.
  static Future<void> saveSelections(String bookingId, List<String> ids, int kuota, double hargaTambahan) async {
    await _c.from('photo_selections').delete().eq('booking_id', bookingId);
    if (ids.isEmpty) return;
    final now = DateTime.now();
    final rows = [
      for (var i = 0; i < ids.length; i++)
        {
          'booking_id': bookingId, 'photo_id': ids[i],
          'type': i < kuota ? 'gratis' : 'tambahan', 'amount': i < kuota ? 0 : hargaTambahan,
          'selected_at': now.add(Duration(milliseconds: i)).toIso8601String(),
        }
    ];
    await _c.from('photo_selections').insert(rows);
  }
}
