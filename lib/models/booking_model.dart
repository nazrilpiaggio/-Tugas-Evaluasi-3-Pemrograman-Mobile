import 'payment_model.dart';

class BookingModel {
  final String id, userId, studioId, packageId, tanggal, waktu, status;
  final int jumlah, kuota;
  final double total, hargaTambahan;
  final String studioNama, paketNama, customerNama, customerEmail;
  final String? studioFoto;
  final List<PaymentModel> payments;
  BookingModel({required this.id, required this.userId, required this.studioId, required this.packageId,
      required this.tanggal, required this.waktu, required this.status, required this.jumlah, required this.total,
      this.kuota = 0, this.hargaTambahan = 0, this.studioNama = '', this.paketNama = '', this.customerNama = '', this.customerEmail = '', this.studioFoto,
      this.payments = const []});

  factory BookingModel.fromMap(Map<String, dynamic> m) => BookingModel(
        id: m['booking_id'], userId: m['user_id'], studioId: m['studio_id'], packageId: m['package_id'],
        tanggal: m['tanggal'], waktu: (m['waktu'] as String).substring(0, 5), status: m['status_booking'],
        jumlah: (m['jumlah_orang'] as num).toInt(), total: (m['total_harga'] as num).toDouble(),
        studioNama: m['studios']?['nama_studio'] ?? '', studioFoto: m['studios']?['foto_studio'], paketNama: m['packages']?['nama_paket'] ?? '',
        kuota: (m['packages']?['kuota_foto'] as num?)?.toInt() ?? 0,
        hargaTambahan: (m['packages']?['harga_foto_tambahan'] as num?)?.toDouble() ?? 0,
        customerNama: m['users']?['nama'] ?? '',
        customerEmail: m['users']?['email'] ?? '',
        payments: ((m['payments'] ?? []) as List).map((e) => PaymentModel.fromMap(e)).toList(),
      );

  double get dpDibayar =>
      payments.where((p) => p.type == 'dp' && p.status != 'rejected').fold(0.0, (a, p) => a + p.amount);
  bool get dpVerified => payments.any((p) => p.type == 'dp' && p.status == 'verified');
  bool get dpPending => payments.any((p) => p.type == 'dp' && p.status == 'pending');
  bool get lunas => payments.any((p) => p.type == 'pelunasan' && p.status == 'verified');
  bool get pelunasanPending => payments.any((p) => p.type == 'pelunasan' && p.status == 'pending');
  double get sisa => (total - dpDibayar).clamp(0, double.infinity);
}
