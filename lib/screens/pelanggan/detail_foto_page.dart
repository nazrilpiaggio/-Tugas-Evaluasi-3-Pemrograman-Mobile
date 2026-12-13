import 'package:flutter/material.dart';
import 'package:screen_protector/screen_protector.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../models/photo_model.dart';
import '../../services/firebase_service.dart';
import '../../services/storage_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/vs_app_bar.dart';
import '../../widgets/watermark.dart';
import 'menunggu_verifikasi_page.dart';
import 'pembayaran_dp_page.dart';

/// Pemilihan foto (kuota + foto tambahan), pelunasan, dan unduh foto final.
class DetailFotoPage extends StatefulWidget {
  final String bookingId;
  const DetailFotoPage({super.key, required this.bookingId});
  @override
  State<DetailFotoPage> createState() => _DetailFotoPageState();
}

class _DetailFotoPageState extends State<DetailFotoPage> {
  BookingModel? _b;
  List<PhotoModel> _photos = [];
  Map<String, String> _urls = {};
  final List<String> _sel = []; // urut pilihan
  bool _loading = true, _saving = false;

  @override
  void initState() {
    super.initState();
    _protect(true);
    _load();
  }

  @override
  void dispose() {
    _protect(false);
    super.dispose();
  }

  // Pembatasan screenshot (FLAG_SECURE di Android)
  Future<void> _protect(bool on) async {
    try {
      on ? await ScreenProtector.preventScreenshotOn() : await ScreenProtector.preventScreenshotOff();
    } catch (_) {}
  }

  Future<void> _load() async {
    final b = await DbService.booking(widget.bookingId);
    final photos = (await DbService.photos(widget.bookingId)).where((p) => !p.isExpired).toList();
    final saved = await DbService.selectedPhotoIds(widget.bookingId);
    final urls = await StorageService.signedMany(AppConstants.bucketPhotos, photos.map((p) => p.path).toList());
    if (!mounted) return;
    setState(() {
      _b = b; _photos = photos; _urls = urls;
      _sel..clear()..addAll(saved.where((id) => photos.any((p) => p.id == id)));
      _loading = false;
    });
    // Pelunasan sedang diverifikasi -> tampilkan layar tunggu
    if (b.pelunasanPending && !b.lunas) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => MenungguVerifikasiPage(bookingId: widget.bookingId)));
      });
    }
  }

  int get _extra => (_sel.length - _b!.kuota).clamp(0, 9999);
  int get _gratis => _sel.length - _extra;
  double get _extraCost => _extra * _b!.hargaTambahan;

  PhotoModel _foto(String id) => _photos.firstWhere((p) => p.id == id);

  Widget _baris(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(a, style: const TextStyle(color: Color(0xFF5E5558), fontSize: 14))),
          Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w800, fontSize: 14)),
        ]),
      );

  Future<void> _lanjut() async {
    final b = _b!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: AppTheme.pink, shape: BoxShape.circle),
                  child: const Icon(Icons.photo_library_outlined, color: AppTheme.red, size: 28),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Konfirmasi Pilihan Foto',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              const Text('Apakah kamu yakin ingin melanjutkan ke pembayaran dengan pilihan foto berikut?',
                  textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF5E5558), fontSize: 14, height: 1.4)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppTheme.pink, borderRadius: BorderRadius.circular(18)),
                child: Column(children: [
                  _baris('Foto dipilih', '${_sel.length}/${_photos.length}'),
                  _baris('Foto gratis', '$_gratis'),
                  _baris('Foto tambahan', '$_extra × ${rp(b.hargaTambahan)}'),
                  const Divider(height: 18, color: AppTheme.pinkBorder),
                  _baris('Biaya tambahan', rp(_extraCost)),
                ]),
              ),
              const SizedBox(height: 14),
              const Text('Kamu masih bisa kembali untuk mengubah pilihan foto.',
                  textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF5E5558), fontSize: 13)),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(c, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.red,
                        side: const BorderSide(color: AppTheme.red),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Periksa Lagi', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(c, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFB80F22),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Ya, Lanjutkan', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
    if (ok != true) return;
    setState(() => _saving = true);
    try {
      await DbService.saveSelections(b.id, _sel, b.kuota, b.hargaTambahan);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PembayaranPage(
            bookingId: b.id,
            amount: b.sisa + _extraCost,
            type: 'pelunasan',
            ringkasan: RingkasanPelunasan(
              hargaPaket: b.total,
              dp: b.dpDibayar,
              hargaTambahan: b.hargaTambahan,
              fotoTambahan: _extra,
              fotoUrls: [for (final id in _sel) _urls[_foto(id).path] ?? ''],
            ),
          ),
        ),
      );
      if (mounted) await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _unduh(PhotoModel p) async {
    final u = _urls[p.path];
    if (u != null) await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
  }

  Future<void> _unduhSemua() async {
    for (final id in _sel) {
      await _unduh(_foto(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || (_b?.pelunasanPending ?? false) && !(_b?.lunas ?? false)) {
      return Scaffold(
          backgroundColor: AppTheme.bg,
          appBar: vsAppBar(context, 'Foto'),
          body: const Center(child: CircularProgressIndicator()));
    }
    final b = _b!;
    if (_photos.isEmpty) {
      return Scaffold(
          backgroundColor: AppTheme.bg,
          appBar: vsAppBar(context, 'Foto'),
          body: const Center(child: Text('Foto belum tersedia atau masa akses sudah berakhir.')));
    }
    return b.lunas ? _final(b) : _pilih(b);
  }

  // ================= Mode unduh (sudah lunas) =================
  Widget _final(BookingModel b) {
    final chosen = [for (final id in _sel) _foto(id)];
    final akhir = _photos.map((p) => p.expiredAt).reduce((a, c) => a.isBefore(c) ? a : c);
    final hari = (akhir.difference(DateTime.now()).inHours / 24).ceil().clamp(0, 9999);
    Widget kecil(IconData i, double s) => Icon(i, size: s, color: AppTheme.red);
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: vsAppBar(context, 'Foto Final', showBack: false),
      body: ResponsiveHelper.center(
        Column(children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  kecil(Icons.add, 14), const SizedBox(width: 10), kecil(Icons.star_rounded, 11), const SizedBox(width: 10),
                  kecil(Icons.add, 18), const SizedBox(width: 10), kecil(Icons.star_rounded, 11), const SizedBox(width: 10),
                  kecil(Icons.add, 14),
                ]),
                const SizedBox(height: 10),
                const Text('Foto kamu sudah siap!',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                const Text('Semua foto bisa diunduh sekarang. Selamat!',
                    textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 14)),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppTheme.pink, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.pinkBorder)),
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.photo_library_outlined, color: AppTheme.red, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Akses tersedia $hari hari lagi', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                        const SizedBox(height: 2),
                        const Text('Unduh foto sebelum masa akses berakhir.', style: TextStyle(color: Color(0xFF5E5558), fontSize: 12)),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: ResponsiveHelper.gridCount(context, phone: 3), mainAxisSpacing: 8, crossAxisSpacing: 8),
                  itemCount: chosen.length,
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(fit: StackFit.expand, children: [
                      Image.network(_urls[chosen[i].path] ?? '', fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(color: Colors.grey.shade300)),
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Material(
                          color: Colors.white.withOpacity(.92),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _unduh(chosen[i]),
                            child: const SizedBox(width: 30, height: 30, child: Icon(Icons.file_download_outlined, size: 17, color: AppTheme.red)),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                      color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.border)),
                  child: Column(children: [
                    _infoBaris('Status Pembayaran', 'Lunas', const Color(0xFF0B9A5B)),
                    const Divider(height: 1, color: AppTheme.border),
                    _infoBaris('Foto Tersedia', '${chosen.length} foto', null),
                  ]),
                ),
              ]),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.paddingOf(context).bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              CustomButton(label: 'Unduh Semua Foto', onPressed: chosen.isEmpty ? null : _unduhSemua),
              const SizedBox(height: 12),
              SizedBox(
                height: 54,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.red,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppTheme.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  child: const Text('Kembali ke Foto Saya', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ),
              ),
            ]),
          ),
        ]),
        maxWidth: 600,
      ),
    );
  }

  Widget _infoBaris(String a, String b, Color? warna) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(children: [
          Expanded(child: Text(a, style: const TextStyle(color: AppTheme.muted, fontSize: 14))),
          Text(b, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: warna)),
        ]),
      );

  // ================= Mode pemilihan =================
  Widget _pilih(BookingModel b) {
    final total = _photos.length;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: vsAppBar(context, 'Pilih Foto',
          trailing: Text('${_sel.length} foto', style: const TextStyle(color: AppTheme.red, fontWeight: FontWeight.w900, fontSize: 14))),
      body: ResponsiveHelper.center(
        Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppTheme.border))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Pilih ${b.kuota} foto gratis', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(
                    child: Text('Foto tambahan: ${rp(b.hargaTambahan)}/foto',
                        style: const TextStyle(color: AppTheme.muted, fontSize: 12))),
                Text('$_gratis/${b.kuota} Foto Gratis Dipilih',
                    style: const TextStyle(color: AppTheme.red, fontWeight: FontWeight.w900, fontSize: 12)),
              ]),
              const SizedBox(height: 10),
              Text.rich(TextSpan(children: [
                const TextSpan(text: 'Foto dipilih: '),
                TextSpan(text: '${_sel.length}/$total', style: const TextStyle(fontWeight: FontWeight.w900)),
              ]), style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: total == 0 ? 0 : (_sel.length / total).clamp(0, 1).toDouble(),
                  color: AppTheme.red,
                  backgroundColor: const Color(0xFFE6E0E1),
                ),
              ),
              const SizedBox(height: 6),
              Text('$_gratis dari ${b.kuota} foto dipilih (termasuk paket)',
                  style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
            ]),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(2),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: ResponsiveHelper.gridCount(context, phone: 3), mainAxisSpacing: 2, crossAxisSpacing: 2),
              itemCount: _photos.length,
              itemBuilder: (_, i) {
                final p = _photos[i];
                final on = _sel.contains(p.id);
                return GestureDetector(
                  onTap: () => setState(() => on ? _sel.remove(p.id) : _sel.add(p.id)),
                  child: Stack(fit: StackFit.expand, children: [
                    Image.network(_urls[p.path] ?? '', fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(color: Colors.grey.shade300)),
                    const PhotoWatermark(fontSize: 9),
                    if (on) Container(color: AppTheme.red.withOpacity(.22)),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: on ? AppTheme.red : Colors.white.withOpacity(.78),
                          border: on ? Border.all(color: Colors.white, width: 1.5) : null,
                        ),
                        child: on
                            ? Text('${_sel.indexOf(p.id) + 1}',
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900))
                            : null,
                      ),
                    ),
                  ]),
                );
              },
            ),
          ),
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + MediaQuery.paddingOf(context).bottom),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                    color: AppTheme.pink, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.pinkBorder)),
                child: Column(children: [
                  _ringkas('Foto dipilih', '${_sel.length}/$total'),
                  _ringkas('Foto gratis', '$_gratis'),
                  _ringkas('Foto tambahan', '$_extra × ${rp(b.hargaTambahan)} = ${rp(_extraCost)}'),
                ]),
              ),
              const SizedBox(height: 10),
              CustomButton(label: 'Lanjut Pembayaran', loading: _saving, onPressed: _sel.isEmpty ? null : _lanjut),
            ]),
          ),
        ]),
        maxWidth: 700,
      ),
    );
  }

  Widget _ringkas(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(a, style: const TextStyle(color: Color(0xFF5E5558), fontSize: 13))),
          Text(b, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        ]),
      );
}
