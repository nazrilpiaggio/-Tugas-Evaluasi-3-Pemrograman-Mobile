import 'package:flutter/material.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../models/photo_model.dart';
import '../../services/firebase_service.dart';
import '../../services/storage_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/studio_card.dart';
import '../../widgets/watermark.dart';
import 'detail_foto_page.dart';

const _bln = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
String tglIndo(String iso) {
  final d = DateTime.tryParse(iso);
  return d == null ? iso : '${d.day} ${_bln[d.month - 1]} ${d.year}';
}

class _Item {
  final BookingModel b;
  final List<PhotoModel> aktif; // foto yang belum kedaluwarsa
  final bool adaFoto; // pernah diunggah (walau sudah kedaluwarsa)
  final List<String> dipilih;
  final Map<String, String> urls;
  _Item(this.b, this.aktif, this.adaFoto, this.dipilih, this.urls);

  /// Foto yang tampil di strip: sesudah lunas hanya yang dipilih.
  List<PhotoModel> get strip {
    if (!b.lunas) return aktif;
    return [for (final id in dipilih) ...aktif.where((p) => p.id == id)];
  }

  int get sisaHari {
    if (aktif.isEmpty) return 0;
    final akhir = aktif.map((p) => p.expiredAt).reduce((a, b) => a.isBefore(b) ? a : b);
    return (akhir.difference(DateTime.now()).inHours / 24).ceil().clamp(0, 9999);
  }
}

class FotoSayaPage extends StatefulWidget {
  const FotoSayaPage({super.key});
  @override
  State<FotoSayaPage> createState() => _FotoSayaPageState();
}

class _FotoSayaPageState extends State<FotoSayaPage> {
  late Future<List<_Item>> _f = _load();
  void _reload() => setState(() => _f = _load());

  Future<List<_Item>> _load() async {
    final bookings = (await DbService.myBookings()).where((b) => b.dpVerified).toList();
    final items = <_Item>[];
    for (final b in bookings) {
      final semua = await DbService.photos(b.id);
      final aktif = semua.where((p) => !p.isExpired).toList();
      final dipilih = semua.isEmpty ? <String>[] : await DbService.selectedPhotoIds(b.id);
      final item = _Item(b, aktif, semua.isNotEmpty, dipilih, const {});
      final tampil = item.strip.take(4).map((p) => p.path).toList();
      final urls = await StorageService.signedMany(AppConstants.bucketPhotos, tampil);
      items.add(_Item(b, aktif, semua.isNotEmpty, dipilih, urls));
    }
    return items;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: AppBar(
          title: const Text('Foto Saya', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          shape: const Border(bottom: BorderSide(color: AppTheme.border)),
        ),
        body: FutureBuilder<List<_Item>>(
          future: _f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
            final items = s.data!;
            if (items.isEmpty) {
              return const Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.image_outlined, size: 48, color: Color(0xFFDCD3D5)),
                  SizedBox(height: 12),
                  Text('Belum ada sesi terkonfirmasi', style: TextStyle(color: AppTheme.muted)),
                ]),
              );
            }
            final tersedia = items.where((i) => i.aktif.isNotEmpty).toList();
            final menunggu = items.where((i) => i.aktif.isEmpty).toList();
            return ResponsiveHelper.center(
              ListView(padding: const EdgeInsets.all(20), children: [
                if (tersedia.isNotEmpty) ...[
                  const Text('Foto Tersedia', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  for (final i in tersedia) _kartu(c, i),
                ],
                if (menunggu.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.only(bottom: 12, top: tersedia.isEmpty ? 0 : 8),
                    child: const Text('Menunggu Foto', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  for (final i in menunggu) _kartu(c, i),
                ],
              ]),
              maxWidth: 700,
            );
          },
        ),
      );

  (String, Color) _status(_Item i) {
    if (i.aktif.isEmpty) return i.adaFoto ? ('Kedaluwarsa', Colors.grey) : ('Menunggu Foto', Colors.orange);
    if (i.b.lunas) return ('Pelunasan OK', Colors.green);
    if (i.b.pelunasanPending) return ('Menunggu Verifikasi', Colors.orange);
    return ('Foto Tersedia', AppTheme.red);
  }

  Widget _kartu(BuildContext c, _Item i) {
    final (label, warna) = _status(i);
    final b = i.b;
    final bisaBuka = i.aktif.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 14, offset: const Offset(0, 5))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: bisaBuka
                ? () async {
                    await Navigator.push(c, MaterialPageRoute(builder: (_) => DetailFotoPage(bookingId: b.id)));
                    if (mounted) _reload();
                  }
                : () => ScaffoldMessenger.of(c).showSnackBar(SnackBar(
                    content: Text(i.adaFoto
                        ? 'Masa akses foto sudah berakhir.'
                        : 'Foto akan muncul setelah admin mengunggah hasil sesi.'))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _strip(i),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                        child: Text(b.studioNama,
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15))),
                    StatusChip(label, color: warna),
                  ]),
                  const SizedBox(height: 6),
                  Text('Tanggal: ${tglIndo(b.tanggal)} · ${b.jumlah} orang',
                      style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        const TextSpan(text: 'Dipilih: ', style: TextStyle(color: AppTheme.muted)),
                        TextSpan(text: '${i.dipilih.length}/${i.aktif.length} foto', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]), style: const TextStyle(fontSize: 13)),
                    ),
                    if (bisaBuka) StatusChip('${i.sisaHari} hari tersisa', color: AppTheme.red),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _strip(_Item i) {
    final foto = i.strip;
    if (foto.isEmpty) {
      return Container(
        height: 80,
        width: double.infinity,
        color: AppTheme.pink,
        child: Icon(i.adaFoto ? Icons.lock_clock_outlined : Icons.hourglass_empty_rounded, color: AppTheme.red.withOpacity(.5)),
      );
    }
    return LayoutBuilder(builder: (_, c) {
      final w = c.maxWidth / 4;
      final tampil = foto.take(4).toList();
      final sisa = foto.length - 4;
      return Row(children: [
        for (var k = 0; k < tampil.length; k++)
          Container(
            width: w,
            height: 80,
            decoration: const BoxDecoration(border: Border(right: BorderSide(color: Colors.white, width: 1.5))),
            child: Stack(fit: StackFit.expand, children: [
              Image.network(i.urls[tampil[k].path] ?? '', fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(color: Colors.grey.shade300)),
              const PhotoWatermark(fontSize: 8, fit: false),
              if (k == 3 && sisa > 0)
                Container(
                  color: Colors.black54,
                  alignment: Alignment.center,
                  child: Text('+$sisa', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                ),
            ]),
          ),
      ]);
    });
  }
}
