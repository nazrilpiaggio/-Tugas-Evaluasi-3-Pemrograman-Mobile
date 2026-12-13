import 'package:flutter/material.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/booking_history_model.dart';
import '../../models/studio_model.dart';
import '../../services/booking_history_service.dart';
import '../../services/local_database.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/custom_button.dart';
import 'pembayaran_dp_page.dart';

class KonfirmasiBookingPage extends StatefulWidget {
  final StudioModel studio;
  final PackageModel paket;
  final int jumlah;
  final String tanggal, waktu;
  const KonfirmasiBookingPage({super.key, required this.studio, required this.paket, required this.jumlah,
      required this.tanggal, required this.waktu});
  @override
  State<KonfirmasiBookingPage> createState() => _KonfirmasiBookingPageState();
}

class _KonfirmasiBookingPageState extends State<KonfirmasiBookingPage> {
  bool _loading = false;

  Future<void> _confirm(double total, double dp) async {
    setState(() => _loading = true);
    try {
      // cek ulang agar tidak bentrok jadwal
      final booked = await DbService.bookedTimes(widget.studio.id, widget.tanggal);
      if (booked.contains(widget.waktu)) throw 'Jadwal baru saja diambil orang lain. Pilih waktu lain.';
      final id = await DbService.createBooking(studioId: widget.studio.id, packageId: widget.paket.id,
          jumlah: widget.jumlah, tanggal: widget.tanggal, waktu: widget.waktu, total: total);
      // Simpan salinan ke riwayat lokal (SQLite). Kegagalan lokal tidak boleh membatalkan booking.
      try {
        await BookingHistoryService.create(BookingHistoryModel(
          userId: LocalDatabase.currentUserId,
          bookingId: id,
          studioNama: widget.studio.nama,
          paketNama: widget.paket.nama,
          tanggal: widget.tanggal,
          waktu: widget.waktu,
          jumlah: widget.jumlah,
          total: total,
          createdAt: DateTime.now().toIso8601String(),
        ));
      } catch (_) {}
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => PembayaranPage(bookingId: id, amount: dp, type: 'dp')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _row(String a, String b, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(a, style: const TextStyle(color: Colors.grey)),
          Text(b, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.w500, color: color)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final total = widget.paket.harga * widget.jumlah;
    final dp = (total * AppConstants.dpPercent).roundToDouble();
    return Scaffold(
      appBar: AppBar(title: const Text('Konfirmasi Booking')),
      body: ResponsiveHelper.center(ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
          _row('Studio', widget.studio.nama),
          _row('Paket', widget.paket.nama),
          _row('Jumlah Orang', '${widget.jumlah} orang'),
          _row('Tanggal', widget.tanggal),
          _row('Waktu', widget.waktu),
          _row('Durasi', '${widget.paket.durasi} menit'),
          _row('Kuota Foto', '${widget.paket.kuota} foto'),
          const Divider(),
          _row('Total Harga', rp(total), bold: true, color: AppTheme.red),
          _row('DP (${(AppConstants.dpPercent * 100).round()}%)', rp(dp), bold: true),
          _row('Sisa Pembayaran', rp(total - dp)),
        ]))),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12), padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(10)),
          child: const Text('Pembayaran DP akan diverifikasi manual oleh admin sebelum booking terkonfirmasi.'),
        ),
        CustomButton(label: 'Konfirmasi Booking', loading: _loading, onPressed: () => _confirm(total, dp)),
      ])),
    );
  }
}
