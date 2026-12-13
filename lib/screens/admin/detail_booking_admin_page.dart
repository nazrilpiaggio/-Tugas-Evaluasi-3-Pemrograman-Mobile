import 'package:flutter/material.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../models/payment_model.dart';
import '../../services/firebase_service.dart';
import '../../services/storage_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/studio_card.dart';
import '../../widgets/vs_app_bar.dart';
import '../pelanggan/status_booking_page.dart' show statusColor, statusLabel;
import 'upload_foto_page.dart';

class DetailBookingAdminPage extends StatefulWidget {
  final String bookingId;
  const DetailBookingAdminPage({super.key, required this.bookingId});
  @override
  State<DetailBookingAdminPage> createState() => _DetailBookingAdminPageState();
}

class _DetailBookingAdminPageState extends State<DetailBookingAdminPage> {
  BookingModel? _b;
  int _jumlahFoto = 0;
  bool _busy = false;
  bool _sudahCek = false; // checkbox "saya sudah mengecek ..."

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _msg(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _load() async {
    try {
      final b = await DbService.booking(widget.bookingId);
      final foto = await DbService.photos(widget.bookingId);
      if (mounted) {
        setState(() {
          _b = b;
          _jumlahFoto = foto.length;
        });
      }
    } catch (e) {
      _msg('Gagal memuat: $e');
    }
  }

  /// Jalankan aksi, tampilkan error kalau gagal, lalu muat ulang data.
  Future<void> _act(Future<void> Function() f, String okMsg) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await f();
      _sudahCek = false;
      await _load();
      _msg(okMsg);
    } catch (e) {
      _msg('Gagal: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _lihatBukti(PaymentModel p) async {
    if (p.proofUrl == null) {
      _msg('Customer belum mengunggah bukti.');
      return;
    }
    try {
      final url = await StorageService.signed(AppConstants.bucketProofs, p.proofUrl!);
      if (!mounted) return;
      showDialog(context: context, builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(url))));
    } catch (e) {
      _msg('Gagal membuka bukti: $e');
    }
  }

  // ---------- potongan tampilan ----------

  // banner foto studio + kode booking + status
  Widget _banner(BookingModel b) => SizedBox(
        height: 84,
        child: Stack(fit: StackFit.expand, children: [
          netImg(b.studioFoto),
          Container(color: Colors.black.withOpacity(.38)),
          Positioned(
            left: 16,
            bottom: 12,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(b.studioNama, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              Text(kodeBooking(b),
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
            ]),
          ),
          Positioned(right: 14, bottom: 16, child: StatusBookingChip(b, adaFoto: _jumlahFoto > 0)),
        ]),
      );

  Widget _baris(String label, String nilai) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.border))),
        child: Row(children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(nilai,
                textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ]),
      );

  Widget _kartuInfo(BookingModel b) {
    final dp = b.dpDibayar > 0 ? b.dpDibayar : b.total * AppConstants.dpPercent;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(children: [
        _banner(b),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            _baris('Customer', b.customerNama),
            _baris('Email', b.customerEmail),
            _baris('Tanggal', '${tglIndo(b.tanggal)} · ${b.waktu}'),
            _baris('Peserta', '${b.jumlah} orang'),
            _baris('Paket', b.paketNama),
            _baris('Metode Bayar', b.payments.isEmpty ? '-' : b.payments.first.method),
            _baris('Total', rp(b.total)),
            _baris('DP', rp(dp)),
          ]),
        ),
      ]),
    );
  }

  Widget _catatan(String teks, {bool hijau = true}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: hijau ? const Color(0xFFD1FAE5) : const Color(0xFFF3EDED),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: hijau ? const Color(0xFF9FE7C8) : AppTheme.border),
        ),
        child: Row(children: [
          Icon(hijau ? Icons.check : Icons.info_outline,
              size: 18, color: hijau ? const Color(0xFF047857) : AppTheme.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(teks,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: hijau ? const Color(0xFF065F46) : AppTheme.muted)),
          ),
        ]),
      );

  Widget _tombol(String label, VoidCallback? onTap, {bool merah = true}) => SizedBox(
        height: 48,
        child: Material(
          color: merah ? Colors.transparent : Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            decoration: BoxDecoration(
              gradient: merah && onTap != null ? AppTheme.gradient : null,
              color: merah ? (onTap == null ? const Color(0xFFE6DCDE) : null) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: merah ? null : Border.all(color: AppTheme.border),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Center(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: merah ? (onTap == null ? const Color(0xFFA89DA0) : Colors.white) : AppTheme.ink)),
              ),
            ),
          ),
        ),
      );

  // kartu pink untuk verifikasi pembayaran (DP / pelunasan)
  Widget _kartuVerifikasi(PaymentModel p) {
    final jenis = p.type == 'dp' ? 'DP' : 'Pelunasan';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.pink,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.pinkBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('VERIFIKASI PEMBAYARAN ${jenis.toUpperCase()}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppTheme.red)),
        const SizedBox(height: 8),
        Text('Customer mengklaim telah mengirim $jenis ${rp(p.amount)} via ${p.method}',
            style: const TextStyle(fontSize: 14, color: Color(0xFF4A4144))),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () => _lihatBukti(p),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text('Lihat bukti pembayaran',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.red)),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(children: [
            Checkbox(
              value: _sudahCek,
              activeColor: AppTheme.red,
              onChanged: (v) => setState(() => _sudahCek = v ?? false),
            ),
            Expanded(
              child: Text('Saya sudah mengecek bahwa $jenis sudah masuk ke rekening',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF4A4144))),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            flex: 3,
            child: _tombol('Verifikasi', (_sudahCek && !_busy)
                ? () => _act(() => DbService.verifyPayment(p, true), 'Pembayaran diverifikasi.')
                : null),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: _tombol('Tolak', _busy ? null : () => _act(() => DbService.verifyPayment(p, false), 'Pembayaran ditolak.'),
                merah: false),
          ),
        ]),
      ]),
    );
  }

  // baris "Foto & Transaksi" -> buka daftar pembayaran
  Widget _barisFotoTransaksi(BookingModel b) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _bukaFotoTransaksi(b),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: const Row(children: [
              Expanded(child: Text('Foto & Transaksi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
              Icon(Icons.chevron_right, color: AppTheme.muted),
            ]),
          ),
        ),
      );

  void _bukaFotoTransaksi(BookingModel b) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Foto & Transaksi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('$_jumlahFoto foto sudah diunggah', style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
          const SizedBox(height: 12),
          if (b.payments.isEmpty) const Text('Belum ada pembayaran.'),
          ...b.payments.map((p) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${p.type == 'dp' ? 'DP' : 'Pelunasan'} • ${p.method}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(rp(p.amount), style: const TextStyle(color: AppTheme.red, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  StatusChip(statusLabel(p.status), color: statusColor(p.status)),
                  TextButton(onPressed: () => _lihatBukti(p), child: const Text('Lihat Bukti')),
                ]),
              )),
        ]),
      ),
    );
  }

  // bagian di bawah kartu info, tergantung status booking
  Widget _bagianAksi(BookingModel b) {
    final menunggu = b.payments.where((p) => p.status == 'pending').toList();
    if (menunggu.isNotEmpty) return _kartuVerifikasi(menunggu.first);

    if (b.status == 'completed') {
      return Column(children: [
        _catatan('Sesi selesai — foto sudah tersedia untuk customer'),
        const SizedBox(height: 12),
        _barisFotoTransaksi(b),
      ]);
    }

    if (b.status == 'confirmed') {
      return Column(children: [
        _catatan('DP terverifikasi — notifikasi dikirim ke customer'),
        const SizedBox(height: 14),
        CustomButton(
          label: 'Unggah Foto Sesi',
          icon: Icons.arrow_drop_up,
          onPressed: _busy
              ? null
              : () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => UploadFotoPage(booking: b)));
                  _load();
                },
        ),
        // kalau foto sudah ada tapi belum ditandai selesai
        if (_jumlahFoto > 0) ...[
          const SizedBox(height: 10),
          CustomButton(
            label: 'Tandai Sesi Selesai',
            outlined: true,
            onPressed: _busy
                ? null
                : () => _act(() => DbService.setBookingStatus(b.id, 'completed'), 'Sesi ditandai selesai.'),
          ),
        ],
        const SizedBox(height: 4),
        _barisFotoTransaksi(b),
      ]);
    }

    if (b.status == 'cancelled') return _catatan('Booking ini sudah dibatalkan.', hijau: false);

    // pending, belum ada pembayaran
    return Column(children: [
      _catatan('Menunggu customer mengirim DP.', hijau: false),
      TextButton(
        onPressed: _busy ? null : () => _act(() => DbService.setBookingStatus(b.id, 'cancelled'), 'Booking dibatalkan.'),
        child: const Text('Batalkan Booking'),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final b = _b;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: vsAppBar(context, 'Detail Booking'),
      body: b == null
          ? const Center(child: CircularProgressIndicator())
          : ResponsiveHelper.center(ListView(padding: const EdgeInsets.all(16), children: [
              if (_busy) const LinearProgressIndicator(),
              _kartuInfo(b),
              const SizedBox(height: 14),
              _bagianAksi(b),
            ])),
    );
  }
}
