import 'package:flutter/material.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../models/studio_model.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/studio_card.dart' show netImg;
import '../../widgets/vs_app_bar.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});
  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  int _range = 0; // 0 minggu, 1 bulan, 2 tahun
  final _namaRange = ['Minggu Ini', 'Bulan Ini', 'Tahun Ini'];
  final _kataRange = ['minggu', 'bulan', 'tahun'];
  late Future<List<Object>> _f = _load();

  DateTime get _mulai {
    final n = DateTime.now();
    if (_range == 0) return DateTime(n.year, n.month, n.day).subtract(Duration(days: n.weekday - 1));
    if (_range == 1) return DateTime(n.year, n.month, 1);
    return DateTime(n.year, 1, 1);
  }

  DateTime get _akhir {
    final m = _mulai;
    if (_range == 0) return m.add(const Duration(days: 7));
    if (_range == 1) return DateTime(m.year, m.month + 1, 1);
    return DateTime(m.year + 1, 1, 1);
  }

  Future<List<Object>> _load() => Future.wait<Object>([
        DbService.allBookings(),
        DbService.studios(onlyActive: false),
        DbService.fotoTambahanTotal(_mulai, _akhir),
      ]);

  String _tgl(DateTime d) => d.toIso8601String().substring(0, 10);

  // ---------- potongan tampilan ----------

  Widget _pilihRange() => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  _range = i;
                  _f = _load();
                }),
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _range == i ? AppTheme.red : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_namaRange[i],
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _range == i ? Colors.white : AppTheme.muted)),
                ),
              ),
            ),
        ]),
      );

  Widget _kartuTotal(double total, int jumlahBooking) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
              colors: [Color(0xFFE8192C), Color(0xFFB30F22)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          boxShadow: [BoxShadow(color: AppTheme.red.withOpacity(.25), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Total Pendapatan', style: TextStyle(color: Colors.white, fontSize: 13)),
          const SizedBox(height: 4),
          Text(rp(total), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('$jumlahBooking booking · ${_kataRange[_range]}',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      );

  Widget _kartuPutih(String judul, Widget isi) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(judul,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppTheme.muted)),
          const SizedBox(height: 8),
          isi,
        ]),
      );

  Widget _barisRincian(String label, double nilai, {bool terakhir = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: terakhir ? null : const Border(bottom: BorderSide(color: AppTheme.border)),
        ),
        child: Row(children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: terakhir ? FontWeight.w700 : FontWeight.w500,
                  color: terakhir ? AppTheme.ink : const Color(0xFF6B6165))),
          const Spacer(),
          Text(rp(nilai),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: terakhir ? AppTheme.red : AppTheme.ink)),
        ]),
      );

  Widget _kotakStat(String angka, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(color: const Color(0xFFF8F4F4), borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            Text(angka, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.red)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
          ]),
        ),
      );

  Widget _barisStudio(StudioModel s, int jumlah, double pendapatan, bool terakhir) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: terakhir ? null : const Border(bottom: BorderSide(color: AppTheme.border)),
        ),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(width: 36, height: 36, child: netImg(s.foto)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.nama, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              Text('$jumlah booking', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
            ]),
          ),
          Text(rp(pendapatan), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppTheme.red)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: vsAppBar(context, 'Laporan'),
        body: FutureBuilder<List<Object>>(
          future: _f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));

            final semua = s.data![0] as List<BookingModel>;
            final studios = s.data![1] as List<StudioModel>;
            final fotoTambahan = s.data![2] as double;

            // booking yang tanggal sesinya ada di periode ini
            final dari = _tgl(_mulai), sampai = _tgl(_akhir);
            final booking = semua.where((b) => b.tanggal.compareTo(dari) >= 0 && b.tanggal.compareTo(sampai) < 0).toList();

            // pembayaran terverifikasi pada periode ini (beserta bookingnya)
            double dp = 0, pelunasan = 0;
            final pendapatanStudio = <String, double>{};
            for (final b in semua) {
              for (final p in b.payments) {
                if (p.status != 'verified' || p.paidAt == null) continue;
                if (p.paidAt!.isBefore(_mulai) || !p.paidAt!.isBefore(_akhir)) continue;
                if (p.type == 'dp') {
                  dp += p.amount;
                } else {
                  pelunasan += p.amount;
                }
                pendapatanStudio[b.studioId] = (pendapatanStudio[b.studioId] ?? 0) + p.amount;
              }
            }
            // foto tambahan sudah termasuk di dalam pelunasan, jadi dipisah saja untuk rinciannya
            final extra = fotoTambahan > pelunasan ? pelunasan : fotoTambahan;
            final total = dp + pelunasan;

            final selesai = booking.where((b) => b.status == 'completed').length;
            final menunggu = booking.where((b) => b.status == 'pending').length;
            final aktif = booking.where((b) => b.status == 'confirmed').length;

            return ResponsiveHelper.center(ListView(padding: const EdgeInsets.all(16), children: [
              _pilihRange(),
              const SizedBox(height: 14),
              _kartuTotal(total, booking.length),
              _kartuPutih(
                'RINCIAN PENDAPATAN',
                Column(children: [
                  _barisRincian('Pembayaran DP', dp),
                  _barisRincian('Pelunasan', pelunasan - extra),
                  _barisRincian('Foto Tambahan', extra),
                  _barisRincian('Total Transaksi', total, terakhir: true),
                ]),
              ),
              _kartuPutih(
                'STATISTIK BOOKING',
                Column(children: [
                  Row(children: [
                    _kotakStat('${booking.length}', 'Total Booking'),
                    const SizedBox(width: 10),
                    _kotakStat('$selesai', 'Selesai'),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    _kotakStat('$menunggu', 'Menunggu DP'),
                    const SizedBox(width: 10),
                    _kotakStat('$aktif', 'Sesi Aktif'),
                  ]),
                ]),
              ),
              _kartuPutih(
                'REKAP PER STUDIO',
                Column(children: [
                  for (var i = 0; i < studios.length; i++)
                    _barisStudio(
                      studios[i],
                      booking.where((b) => b.studioId == studios[i].id).length,
                      pendapatanStudio[studios[i].id] ?? 0,
                      i == studios.length - 1,
                    ),
                ]),
              ),
              const SizedBox(height: 8),
            ]));
          },
        ),
      );
}
