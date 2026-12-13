import 'package:flutter/material.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../models/studio_model.dart';
import '../../services/auth_service.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/studio_card.dart' show netImg;
import '../auth/login_page.dart';
import 'admin_studio_page.dart';
import 'detail_booking_admin_page.dart';
import 'kelola_booking_page.dart';
import 'kelola_jadwal_page.dart';
import 'laporan_page.dart';

class DashboardAdmin extends StatefulWidget {
  const DashboardAdmin({super.key});
  @override
  State<DashboardAdmin> createState() => _DashboardAdminState();
}

class _DashboardAdminState extends State<DashboardAdmin> {
  late Future<List<Object>> _f = _load();

  Future<List<Object>> _load() => Future.wait<Object>([
        DbService.allBookings(),
        DbService.bookingIdsWithPhotos(),
        DbService.studios(),
      ]);

  void _reload() => setState(() => _f = _load());

  // buka halaman lain, pas balik data dashboard di-refresh
  Future<void> _buka(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _reload();
  }

  Future<void> _keluar() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
  }

  // ---------- potongan-potongan tampilan ----------

  Widget _header() => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: AppTheme.border)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: const [
                    CircleAvatar(radius: 3.5, backgroundColor: AppTheme.red),
                    SizedBox(width: 6),
                    Text('ADMIN PANEL',
                        style: TextStyle(
                            color: AppTheme.red, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1)),
                  ]),
                  const SizedBox(height: 4),
                  const Text('Dashboard', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                ]),
              ),
              Material(
                color: AppTheme.pink,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppTheme.pinkBorder)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _keluar,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text('Keluar',
                        style: TextStyle(color: AppTheme.red, fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );

  Widget _stat(String angka, String judul, String ket, {bool sorot = false}) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: sorot ? AppTheme.pink : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sorot ? AppTheme.red : AppTheme.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(angka,
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: sorot ? AppTheme.red : AppTheme.ink)),
          const SizedBox(height: 6),
          Text(judul, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(ket, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
        ]),
      );

  Widget _label(String teks) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 10),
        child: Text(teks,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppTheme.muted)),
      );

  Widget _menu(String judul, String ket, Widget page) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _buka(page),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(judul, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(ket, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
            ]),
          ),
        ),
      );

  // kartu pink untuk booking yang DP-nya perlu dicek
  Widget _kartuVerifikasi(BookingModel b, bool adaFoto) {
    final bayar = b.payments.firstWhere((p) => p.status == 'pending');
    return GestureDetector(
      onTap: () => _buka(DetailBookingAdminPage(bookingId: b.id)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.pink,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.pinkBorder),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                KodeBadge(kodeBooking(b), putih: true),
                StatusBookingChip(b, adaFoto: adaFoto),
              ]),
              const SizedBox(height: 8),
              Text(b.customerNama.isEmpty ? '-' : b.customerNama,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('${b.studioNama} · ${tglIndo(b.tanggal)}',
                  style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(rp(bayar.amount),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppTheme.red)),
            const SizedBox(height: 2),
            Text(bayar.method, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
          ]),
        ]),
      ),
    );
  }

  Widget _kartuTerbaru(BookingModel b, bool adaFoto) => GestureDetector(
        onTap: () => _buka(DetailBookingAdminPage(bookingId: b.id)),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(width: 40, height: 40, child: netImg(b.studioFoto)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.customerNama.isEmpty ? '-' : b.customerNama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${b.studioNama} · ${tglIndo(b.tanggal)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
              ]),
            ),
            const SizedBox(width: 8),
            StatusBookingChip(b, adaFoto: adaFoto),
          ]),
        ),
      );

  // ---------- build ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Column(children: [
        _header(),
        Expanded(
          child: FutureBuilder<List<Object>>(
            future: _f,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));

              final semua = s.data![0] as List<BookingModel>;
              final adaFoto = s.data![1] as Set<String>;
              final studioAktif = (s.data![2] as List<StudioModel>).length;

              // hitung angka untuk kartu statistik
              final today = DateTime.now().toIso8601String().substring(0, 10);
              final hariIni = semua.where((b) => b.tanggal == today && b.status != 'cancelled').toList();
              final baru = hariIni.where((b) => b.status == 'pending').length;
              final perluVerif = semua.where((b) => b.payments.any((p) => p.status == 'pending')).toList();
              final aktif = semua.where((b) => b.status == 'confirmed').length;
              final belumUpload = semua
                  .where((b) => (b.status == 'confirmed' || b.status == 'completed') && !adaFoto.contains(b.id))
                  .length;

              return ResponsiveHelper.center(ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 24), children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _stat('${hariIni.length}', 'Booking Hari Ini', '+$baru baru', sorot: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _stat('${perluVerif.length}', 'Menunggu Verifikasi', 'DP & pelunasan')),
                ]),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _stat('$aktif', 'Sesi Aktif', 'Sedang berlangsung')),
                  const SizedBox(width: 12),
                  Expanded(child: _stat('$belumUpload', 'Foto Belum Upload', 'Sesi selesai')),
                ]),
                _label('AKSI CEPAT'),
                Row(children: [
                  Expanded(child: _menu('Kelola Booking', '${semua.length} total', const KelolaBookingPage())),
                  const SizedBox(width: 12),
                  Expanded(child: _menu('Jadwal Studio', 'Atur ketersediaan', const KelolaJadwalPage())),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _menu('Kelola Studio', '$studioAktif studio aktif', const AdminStudioPage())),
                  const SizedBox(width: 12),
                  Expanded(child: _menu('Laporan', 'Transaksi & statistik', const LaporanPage())),
                ]),
                _label('MENUNGGU VERIFIKASI DP'),
                if (perluVerif.isEmpty)
                  const Text('Tidak ada pembayaran yang perlu diverifikasi.',
                      style: TextStyle(fontSize: 13, color: AppTheme.muted)),
                ...perluVerif.take(3).map((b) => _kartuVerifikasi(b, adaFoto.contains(b.id))),
                _label('BOOKING TERBARU'),
                ...semua.take(5).map((b) => _kartuTerbaru(b, adaFoto.contains(b.id))),
              ]));
            },
          ),
        ),
      ]),
    );
  }
}
