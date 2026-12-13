import 'package:intl/intl.dart';

class AppConstants {
  // Ganti dengan milik project Supabase kamu (Settings > API)
  static const supabaseUrl = 'https://mynhqekjgtesevesxwlk.supabase.co';
  static const supabaseAnonKey = 'sb_publishable_7NPx5IF__oa2xP77fx2sgA_NxMQnOiY';

  static const bucketPhotos = 'photos';
  static const bucketProofs = 'payment-proofs';
  static const bucketStudios = 'studio-images';

  static const dpPercent = 0.30; // DP 30%
  static const photoValidDays = 30; // masa akses foto
  // Jam sesi 08:00 sampai 20:00 (hapus jam tertentu di sini kalau mau, mis. 12:00 untuk istirahat)
  static final jamSesi = List.generate(13, (i) => '${(8 + i).toString().padLeft(2, '0')}:00');
  static const metodeBayar = ['Transfer BCA', 'Transfer Mandiri', 'QRIS'];
  // Keterangan yang tampil di bawah nama metode pembayaran
  static const metodeDetail = {
    'Transfer BCA': '1234567890 a.n. Visual Space Studio',
    'Transfer Mandiri': '0987654321 a.n. Visual Space Studio',
    'QRIS': 'Scan QR di kasir atau via aplikasi',
  };
}

String rp(num n) => NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0).format(n);

const _namaBulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// "2026-09-18" -> "18 Sep 2026"
String tglIndo(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return '${d.day} ${_namaBulan[d.month - 1]} ${d.year}';
}
