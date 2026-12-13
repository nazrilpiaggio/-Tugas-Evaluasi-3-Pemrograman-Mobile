import 'booking_model.dart';

/// Satu baris tabel `booking_history` (SQLite lokal).
/// Isinya salinan ringkas booking di perangkat + catatan pribadi pelanggan.
class BookingHistoryModel {
  final int? id;
  final String userId, bookingId, studioNama, paketNama, tanggal, waktu, catatan, createdAt;
  final int jumlah;
  final double total;

  const BookingHistoryModel({
    this.id,
    required this.userId,
    required this.bookingId,
    required this.studioNama,
    this.paketNama = '',
    required this.tanggal,
    required this.waktu,
    this.jumlah = 1,
    this.total = 0,
    this.catatan = '',
    required this.createdAt,
  });

  /// Dari data booking di server (dipakai saat "Impor dari server").
  factory BookingHistoryModel.fromBooking(BookingModel b, String userId) => BookingHistoryModel(
        userId: userId,
        bookingId: b.id,
        studioNama: b.studioNama,
        paketNama: b.paketNama,
        tanggal: b.tanggal,
        waktu: b.waktu,
        jumlah: b.jumlah,
        total: b.total,
        createdAt: DateTime.now().toIso8601String(),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'booking_id': bookingId,
        'studio_nama': studioNama,
        'paket_nama': paketNama,
        'tanggal': tanggal,
        'waktu': waktu,
        'jumlah': jumlah,
        'total': total,
        'catatan': catatan,
        'created_at': createdAt,
      };

  factory BookingHistoryModel.fromMap(Map<String, Object?> m) => BookingHistoryModel(
        id: m['id'] as int?,
        userId: m['user_id'] as String,
        bookingId: m['booking_id'] as String,
        studioNama: m['studio_nama'] as String,
        paketNama: (m['paket_nama'] as String?) ?? '',
        tanggal: m['tanggal'] as String,
        waktu: m['waktu'] as String,
        jumlah: (m['jumlah'] as num?)?.toInt() ?? 1,
        total: (m['total'] as num?)?.toDouble() ?? 0,
        catatan: (m['catatan'] as String?) ?? '',
        createdAt: m['created_at'] as String,
      );
}
