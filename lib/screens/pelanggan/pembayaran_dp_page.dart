import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../services/firebase_service.dart';
import '../../services/storage_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/studio_card.dart';
import '../../widgets/vs_app_bar.dart';
import 'menunggu_verifikasi_page.dart';

/// Rincian yang ditampilkan pada pelunasan.
class RingkasanPelunasan {
  final double hargaPaket, dp, hargaTambahan;
  final int fotoTambahan;
  final List<String> fotoUrls; // foto yang dipilih (untuk pratinjau)
  const RingkasanPelunasan({
    required this.hargaPaket,
    required this.dp,
    required this.hargaTambahan,
    required this.fotoTambahan,
    required this.fotoUrls,
  });
  double get sisa => (hargaPaket - dp).clamp(0, double.infinity);
}

/// Dipakai untuk pembayaran DP (type: 'dp') dan pelunasan (type: 'pelunasan').
class PembayaranPage extends StatefulWidget {
  final String bookingId, type;
  final double amount;
  final RingkasanPelunasan? ringkasan; // hanya untuk pelunasan
  const PembayaranPage({super.key, required this.bookingId, required this.amount, this.type = 'dp', this.ringkasan});
  @override
  State<PembayaranPage> createState() => _PembayaranPageState();
}

class _PembayaranPageState extends State<PembayaranPage> {
  String? _metode;
  XFile? _bukti;
  bool _loading = false;

  bool get _dp => widget.type == 'dp';

  Future<void> _pick() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (f != null) setState(() => _bukti = f);
  }

  Future<void> _kirim() async {
    setState(() => _loading = true);
    try {
      final path = await StorageService.uploadProof(widget.bookingId, _bukti!);
      await DbService.addPayment(bookingId: widget.bookingId, type: widget.type,
          amount: widget.amount, method: _metode!, proofPath: path);
      if (!mounted) return;
      if (_dp) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bukti terkirim. Menunggu verifikasi admin.')));
        Navigator.of(context).popUntil((r) => r.isFirst);
      } else {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => MenungguVerifikasiPage(bookingId: widget.bookingId)));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  BoxDecoration get _card => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
      );

  Widget _baris(String a, String b, {Color? warna}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Expanded(child: Text(a, style: const TextStyle(color: Color(0xFF5E5558), fontSize: 14))),
          Text(b, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: warna)),
        ]),
      );

  Widget _totalBox(String label) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppTheme.pink, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.pinkBorder)),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
          Text(rp(widget.amount), style: const TextStyle(color: AppTheme.red, fontWeight: FontWeight.w900, fontSize: 20)),
        ]),
      );

  Widget _ringkasan() {
    final r = widget.ringkasan;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: AppTheme.pink, borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.add, color: AppTheme.red, size: 18),
          ),
          const SizedBox(width: 12),
          const Text('Ringkasan Pembayaran', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        ]),
        const SizedBox(height: 8),
        if (r == null) ...[
          _baris('DP ${(AppConstants.dpPercent * 100).round()}%', rp(widget.amount), warna: AppTheme.red),
          const SizedBox(height: 4),
          _totalBox('Total yang Harus Dibayar'),
        ] else ...[
          _baris('Harga Paket', rp(r.hargaPaket)),
          const Divider(height: 1, color: AppTheme.border),
          _baris('DP ${(AppConstants.dpPercent * 100).round()}%', rp(r.dp), warna: const Color(0xFF0B9A5B)),
          const Divider(height: 1, color: AppTheme.border),
          _baris('Sisa Pelunasan', rp(r.sisa)),
          const Divider(height: 1, color: AppTheme.border),
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Foto Tambahan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          ),
          _baris('Jumlah: ${r.fotoTambahan} foto', '${r.fotoTambahan} × ${rp(r.hargaTambahan)} = ${rp(r.fotoTambahan * r.hargaTambahan)}'),
          const Divider(height: 1, color: AppTheme.border),
          const SizedBox(height: 14),
          _totalBox('Total yang Harus Dibayar'),
        ],
      ]),
    );
  }

  Widget _metodeKartu(String m) {
    final on = _metode == m;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _metode = m),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: on ? AppTheme.pink : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: on ? AppTheme.red : AppTheme.border, width: on ? 1.5 : 1),
          ),
          child: Row(children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: on ? AppTheme.red : const Color(0xFFD8CFD1), width: on ? 7 : 1.5),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                if (AppConstants.metodeDetail[m] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(AppConstants.metodeDetail[m]!, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _unggah() => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: _pick,
        child: CustomPaint(
          painter: _DashedBox(),
          child: Container(
            height: 130,
            width: double.infinity,
            alignment: Alignment.center,
            child: _bukti == null
                ? Column(mainAxisSize: MainAxisSize.min, children: const [
                    Icon(Icons.upload_file_rounded, size: 28, color: AppTheme.muted),
                    SizedBox(height: 10),
                    Text('Unggah Bukti Pembayaran', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  ])
                : ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: FutureBuilder(
                      future: _bukti!.readAsBytes(),
                      builder: (_, s) => s.hasData
                          ? Image.memory(s.data!, fit: BoxFit.cover, width: double.infinity, height: 130)
                          : const SizedBox(),
                    ),
                  ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ready = _metode != null && _bukti != null;
    final r = widget.ringkasan;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: vsAppBar(context, _dp ? 'Pembayaran DP' : 'Pelunasan'),
      bottomNavigationBar: Container(
        color: AppTheme.bg,
        padding: EdgeInsets.fromLTRB(20, 10, 20, 12 + MediaQuery.paddingOf(context).bottom),
        child: CustomButton(
            label: _dp ? 'Bayar DP' : 'Bayar Pelunasan', loading: _loading, onPressed: ready ? _kirim : null),
      ),
      body: ResponsiveHelper.center(
        ListView(padding: const EdgeInsets.all(20), children: [
          if (r != null && r.fotoUrls.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _card,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${r.fotoUrls.length} foto dipilih', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final u in r.fotoUrls.take(8))
                    ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 56, height: 56, child: netImg(u))),
                  if (r.fotoUrls.length > 8)
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AppTheme.pink, borderRadius: BorderRadius.circular(10)),
                      child: Text('+${r.fotoUrls.length - 8}', style: const TextStyle(color: AppTheme.red, fontWeight: FontWeight.w900)),
                    ),
                ]),
              ]),
            ),
            const SizedBox(height: 16),
          ],
          _ringkasan(),
          const SizedBox(height: 24),
          const Text('Metode Pembayaran', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 12),
          for (final m in AppConstants.metodeBayar) _metodeKartu(m),
          const SizedBox(height: 6),
          _unggah(),
          const SizedBox(height: 12),
        ]),
        maxWidth: 600,
      ),
    );
  }
}

class _DashedBox extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20));
    canvas.drawRRect(rr, Paint()..color = Colors.white);
    final path = Path()..addRRect(rr.deflate(.5));
    final p = Paint()
      ..color = const Color(0xFFE2D4D7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 6), p);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
