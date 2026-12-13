import 'package:flutter/material.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/studio_card.dart';
import 'detail_foto_page.dart';
import 'pembayaran_dp_page.dart';

Color statusColor(String s) => switch (s) {
      'confirmed' || 'verified' => Colors.green,
      'completed' => Colors.blue,
      'cancelled' || 'rejected' => Colors.grey,
      _ => Colors.orange,
    };

String statusLabel(String s) => switch (s) {
      'pending' => 'Menunggu',
      'confirmed' => 'Terkonfirmasi',
      'completed' => 'Selesai',
      'cancelled' => 'Dibatalkan',
      'verified' => 'Terverifikasi',
      'rejected' => 'Ditolak',
      _ => s,
    };

enum _Filter { semua, aktif, selesai }

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// "2026-12-16" -> "16 Des 2026"
String _tglIndo(String iso) {
  final d = DateTime.tryParse(iso);
  return d == null ? iso : '${d.day} ${_bulan[d.month - 1]} ${d.year}';
}

class StatusBookingPage extends StatefulWidget {
  /// Dipanggil saat tombol "Pesan Studio Baru" ditekan (pindah ke tab Beranda).
  final VoidCallback? onPesanBaru;
  const StatusBookingPage({super.key, this.onPesanBaru});
  @override
  State<StatusBookingPage> createState() => _StatusBookingPageState();
}

class _StatusBookingPageState extends State<StatusBookingPage> {
  _Filter _filter = _Filter.semua;
  late Future<List<Object>> _f = _load();

  Future<List<Object>> _load() => Future.wait<Object>([DbService.myBookings(), DbService.bookingIdsWithPhotos()]);

  void _reload() => setState(() => _f = _load());

  // Sesi dianggap selesai bila statusnya selesai atau hasil foto sudah tersedia.
  bool _selesai(BookingModel b, Set<String> foto) => b.status == 'completed' || foto.contains(b.id);

  bool _cocok(BookingModel b, Set<String> foto) => switch (_filter) {
        _Filter.semua => true,
        _Filter.aktif => (b.status == 'pending' || b.status == 'confirmed') && !_selesai(b, foto),
        _Filter.selesai => _selesai(b, foto),
      };

  (String, Color) _status(BookingModel b, Set<String> foto) {
    if (b.status != 'cancelled' && foto.contains(b.id)) return ('Foto Tersedia', AppTheme.red);
    return (statusLabel(b.status), statusColor(b.status));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: AppBar(
          title: const Text('Booking Saya', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          shape: const Border(bottom: BorderSide(color: AppTheme.border)),
        ),
        body: ResponsiveHelper.center(
          Column(children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(children: [
                _tab('Semua', _Filter.semua),
                const SizedBox(width: 10),
                _tab('Aktif', _Filter.aktif),
                const SizedBox(width: 10),
                _tab('Selesai', _Filter.selesai),
              ]),
            ),
            const Divider(height: 1, color: AppTheme.border),
            Expanded(
              child: FutureBuilder<List<Object>>(
                future: _f,
                builder: (c, s) {
                  if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                  if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
                  final all = s.data![0] as List<BookingModel>;
                  final foto = s.data![1] as Set<String>;
                  final list = all.where((b) => _cocok(b, foto)).toList();
                  return ListView(padding: const EdgeInsets.all(16), children: [
                    if (list.isEmpty) _kosong(),
                    for (final b in list) _kartu(c, b, foto),
                    const SizedBox(height: 4),
                    _pesanBaru(),
                  ]);
                },
              ),
            ),
          ]),
          maxWidth: 700,
        ),
      );

  Widget _tab(String label, _Filter f) {
    final on = _filter == f;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filter = f),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? null : AppTheme.bg,
            gradient: on ? AppTheme.gradient : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: on ? Colors.white : AppTheme.muted)),
        ),
      ),
    );
  }

  Widget _kosong() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 56),
        child: Column(children: const [
          Icon(Icons.photo_camera_outlined, size: 48, color: Color(0xFFDCD3D5)),
          SizedBox(height: 12),
          Text('Belum ada booking', style: TextStyle(color: AppTheme.muted, fontSize: 15)),
        ]),
      );

  Widget _kartu(BuildContext c, BookingModel b, Set<String> foto) {
    final (label, warna) = _status(b, foto);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.03), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () async {
              await Navigator.push(c, MaterialPageRoute(builder: (_) => DetailBookingPage(bookingId: b.id)));
              if (mounted) _reload();
            },
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(width: 56, height: 56, child: netImg(b.studioFoto)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(
                            child: Text(b.studioNama,
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15))),
                        const SizedBox(width: 8),
                        StatusChip(label, color: warna),
                      ]),
                      const SizedBox(height: 4),
                      Text('${_tglIndo(b.tanggal)} · ${b.waktu}', style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                      const SizedBox(height: 2),
                      Text('${b.jumlah} orang${b.paketNama.isEmpty ? '' : ' · ${b.paketNama}'}',
                          style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                    ]),
                  ),
                ]),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: const BoxDecoration(color: AppTheme.bg, border: Border(top: BorderSide(color: AppTheme.border))),
                child: Row(children: [
                  const Expanded(child: Text('Total', style: TextStyle(color: AppTheme.muted, fontSize: 13))),
                  Text(rp(b.total), style: const TextStyle(color: AppTheme.red, fontWeight: FontWeight.w900, fontSize: 14)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _pesanBaru() => InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: widget.onPesanBaru,
        child: CustomPaint(
          painter: _DashedBorderPainter(),
          child: Container(
            height: 50,
            alignment: Alignment.center,
            child: const Text('+ Pesan Studio Baru',
                style: TextStyle(color: AppTheme.red, fontWeight: FontWeight.w800, fontSize: 14)),
          ),
        ),
      );
}

/// Kotak putus-putus berlatar pink untuk tombol "Pesan Studio Baru".
class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18));
    canvas.drawRRect(rrect, Paint()..color = AppTheme.pink);
    final path = Path()..addRRect(rrect.deflate(.5));
    final paint = Paint()
      ..color = AppTheme.pinkBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Detail booking milik customer (info, DP, sisa, status).
class DetailBookingPage extends StatefulWidget {
  final String bookingId;
  const DetailBookingPage({super.key, required this.bookingId});
  @override
  State<DetailBookingPage> createState() => _DetailBookingPageState();
}

class _DetailBookingPageState extends State<DetailBookingPage> {
  late Future<BookingModel> _f = DbService.booking(widget.bookingId);
  void _reload() => setState(() => _f = DbService.booking(widget.bookingId));

  Widget _row(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(a, style: const TextStyle(color: Colors.grey)), Flexible(child: Text(b, textAlign: TextAlign.right))]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Detail Booking')),
        body: FutureBuilder<BookingModel>(
          future: _f,
          builder: (c, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final b = s.data!;
            return ResponsiveHelper.center(ListView(padding: const EdgeInsets.all(16), children: [
              Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
                _row('Studio', b.studioNama), _row('Paket', b.paketNama),
                _row('Jadwal', '${b.tanggal} • ${b.waktu}'), _row('Jumlah Orang', '${b.jumlah}'),
                const Divider(),
                _row('Total Harga', rp(b.total)), _row('DP', rp(b.dpDibayar)), _row('Sisa Pembayaran', rp(b.sisa)),
                const Divider(),
                _row('Status Booking', statusLabel(b.status)),
                ...b.payments.map((p) => _row('Pembayaran ${p.type}', '${rp(p.amount)} • ${statusLabel(p.status)}')),
              ]))),
              if (b.status == 'confirmed' || b.status == 'completed') Card(
                child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
                  const Text('KODE CHECK-IN', style: TextStyle(color: Colors.grey, letterSpacing: 2, fontSize: 12)),
                  Text('VS-${b.id.substring(0, 6).toUpperCase()}',
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: 4, color: AppTheme.red)),
                  const Text('Tunjukkan kode ini ke admin saat datang.', style: TextStyle(fontSize: 12)),
                ])),
              ),
              const SizedBox(height: 8),
              if (b.payments.where((p) => p.type == 'dp' && p.status != 'rejected').isEmpty && b.status == 'pending')
                CustomButton(label: 'Bayar DP', onPressed: () async {
                  await Navigator.push(c, MaterialPageRoute(builder: (_) => PembayaranPage(
                      bookingId: b.id, amount: (b.total * AppConstants.dpPercent).roundToDouble(), type: 'dp')));
                  _reload();
                }),
              if (b.dpVerified) CustomButton(label: 'Lihat Foto Saya', outlined: true, onPressed: () async {
                await Navigator.push(c, MaterialPageRoute(builder: (_) => DetailFotoPage(bookingId: b.id)));
                _reload();
              }),
            ]));
          },
        ),
      );
}
