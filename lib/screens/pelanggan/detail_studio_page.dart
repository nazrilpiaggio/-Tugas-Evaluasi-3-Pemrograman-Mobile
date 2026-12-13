import 'package:flutter/material.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/studio_model.dart';
import '../../services/favorite_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/studio_card.dart';
import 'pilih_jadwal_page.dart';

class DetailStudioPage extends StatefulWidget {
  final StudioModel studio;
  const DetailStudioPage({super.key, required this.studio});
  @override
  State<DetailStudioPage> createState() => _DetailStudioPageState();
}

class _DetailStudioPageState extends State<DetailStudioPage> {
  late int _orang = _min;
  PackageModel? _pkg;
  bool _fav = false; // status favorit (SQLite lokal)

  int get _min => widget.studio.minOrang ?? 1;
  int get _max => widget.studio.maxOrang ?? 99;

  // Isi bawaan bila studio belum punya data sendiri, supaya semua studio tampil lengkap.
  List<String> get _fasilitas => widget.studio.fasilitas.isNotEmpty
      ? widget.studio.fasilitas
      : [
          'Arahan pose dari fotografer',
          'Panduan pose dasar',
          'Penggunaan properti studio',
          'Akses hasil foto selama ${AppConstants.photoValidDays} hari',
        ];
  List<String> get _properti =>
      widget.studio.properti.isNotEmpty ? widget.studio.properti : ['Latar studio', 'Kursi kecil', 'Properti pendukung'];
  List<String> get _ganti => widget.studio.ketentuanGantiBaju.isNotEmpty
      ? widget.studio.ketentuanGantiBaju
      : [
          'Maksimal 1 kali pergantian pakaian',
          'Pakaian pribadi dibawa oleh Customer',
          'Waktu berganti pakaian termasuk dalam durasi sesi',
        ];

  @override
  void initState() {
    super.initState();
    if (widget.studio.packages.isNotEmpty) _pkg = widget.studio.packages.first;
    _muatFavorit();
  }

  Future<void> _muatFavorit() async {
    try {
      final v = await FavoriteService.isFavorite(widget.studio.id);
      if (mounted) setState(() => _fav = v);
    } catch (_) {}
  }

  Future<void> _toggleFavorit() async {
    try {
      final sekarang = await FavoriteService.toggle(widget.studio);
      if (!mounted) return;
      setState(() => _fav = sekarang);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(sekarang ? 'Ditambahkan ke Studio Favorit' : 'Dihapus dari Studio Favorit'),
            duration: const Duration(seconds: 2)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan favorit: $e')));
    }
  }

  String get _kapasitas => widget.studio.kapasitas?.replaceAll('org', 'orang') ?? '$_min–$_max orang';

  @override
  Widget build(BuildContext context) {
    final s = widget.studio;
    final topPad = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ResponsiveHelper.center(
        Stack(children: [
          Column(children: [
            _hero(s, topPad),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _chips(),
                  const SizedBox(height: 22),
                  const Text('Tentang Studio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text(s.deskripsi.isEmpty ? 'Belum ada deskripsi.' : s.deskripsi,
                      style: const TextStyle(fontSize: 15, height: 1.55, color: Color(0xFF4A4144))),
                  if (s.alamat.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(children: [
                        const Icon(Icons.place_outlined, size: 16, color: AppTheme.muted),
                        const SizedBox(width: 4),
                        Expanded(child: Text(s.alamat, style: const TextStyle(color: AppTheme.muted, fontSize: 13))),
                      ]),
                    ),
                  const SizedBox(height: 16),
                  _fasilitasCard(),
                  const SizedBox(height: 16),
                  _propertiCard(),
                  const SizedBox(height: 16),
                  _gantiBajuCard(),
                  const SizedBox(height: 16),
                  _fotoDigitalCard(s),
                  const SizedBox(height: 16),
                  _hargaCard(s),
                  const SizedBox(height: 16),
                  _jumlahCard(),
                ]),
              ),
            ),
          ]),
          // Tombol tetap di bawah dengan pudar halus
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(16, 24, 16, 12 + MediaQuery.paddingOf(context).bottom),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppTheme.bg.withOpacity(0), AppTheme.bg]),
              ),
              child: CustomButton(
                label: 'Pilih Studio Ini',
                onPressed: _pkg == null
                    ? null
                    : () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => PilihJadwalPage(studio: s, paket: _pkg!, jumlah: _orang))),
              ),
            ),
          ),
        ]),
        maxWidth: 700,
      ),
    );
  }

  // ---------- Hero ----------
  Widget _hero(StudioModel s, double topPad) => SizedBox(
        height: 270 + topPad,
        width: double.infinity,
        child: Stack(fit: StackFit.expand, children: [
          netImg(s.foto),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0x00000000), Color(0xB3000000)],
                stops: [0, .4, 1],
              ),
            ),
          ),
          Positioned(
            top: topPad + 10,
            left: 16,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.pop(context),
                child: const SizedBox(width: 44, height: 44, child: Icon(Icons.chevron_left_rounded, size: 28)),
              ),
            ),
          ),
          Positioned(
            top: topPad + 10,
            right: 16,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _toggleFavorit,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(_fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: AppTheme.red, size: 24),
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 18,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              if ((s.tagline ?? '').isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(color: AppTheme.red, borderRadius: BorderRadius.circular(20)),
                  child: Text(s.tagline!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                ),
              const SizedBox(height: 8),
              Text(s.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
            ]),
          ),
        ]),
      );

  // ---------- Komponen kecil ----------
  BoxDecoration get _cardDeco => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.03), blurRadius: 12, offset: const Offset(0, 4))],
      );

  Widget _chips() {
    final p = _pkg;
    Widget chip(String label, String value) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
                color: AppTheme.pink, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.pinkBorder)),
            child: Column(children: [
              Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(color: AppTheme.red, fontWeight: FontWeight.w900, fontSize: 14)),
            ]),
          ),
        );
    return Row(children: [
      chip('Kapasitas', _kapasitas),
      const SizedBox(width: 10),
      chip('Durasi', p == null ? '-' : '${p.durasi} menit'),
      const SizedBox(width: 10),
      chip('Hasil', p == null ? '-' : '${p.kuota} foto'),
    ]);
  }

  Widget _check(String text, {double size = 22}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(color: AppTheme.pink, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, size: size * .6, color: AppTheme.red),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14, color: Color(0xFF4A4144)))),
        ]),
      );

  Widget _iconBox(IconData icon) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: AppTheme.pink, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: AppTheme.red, size: 20),
      );

  Widget _fasilitasCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDeco,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('Fasilitas & Benefit', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: AppTheme.pink, borderRadius: BorderRadius.circular(20)),
              child: const Text('Termasuk Paket', style: TextStyle(color: AppTheme.red, fontWeight: FontWeight.w800, fontSize: 11)),
            ),
          ]),
          const SizedBox(height: 8),
          for (final f in _fasilitas) _check(f),
          const SizedBox(height: 8),
          const _Dashed(),
          const SizedBox(height: 12),
          Row(children: const [
            Icon(Icons.add, size: 14, color: AppTheme.red),
            SizedBox(width: 8),
            Expanded(
                child: Text('Semua fasilitas di atas gratis dalam paket.',
                    style: TextStyle(color: AppTheme.red, fontSize: 13, fontWeight: FontWeight.w600))),
          ]),
        ]),
      );

  Widget _propertiCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDeco,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _iconBox(Icons.weekend_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                Text('Properti & Aksesori', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                Text('Disesuaikan dengan konsep studio', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (_, c) {
            final w = (c.maxWidth - 10) / 2;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (final p in _properti)
                SizedBox(
                  width: w,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: AppTheme.bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.border)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(color: AppTheme.pink, borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.weekend_outlined, size: 16, color: AppTheme.red),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                          child: const Text('Gratis', style: TextStyle(color: AppTheme.red, fontSize: 10, fontWeight: FontWeight.w800)),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Text(p, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    ]),
                  ),
                ),
            ]);
          }),
        ]),
      );

  Widget _gantiBajuCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDeco,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _iconBox(Icons.checkroom_outlined),
            const SizedBox(width: 12),
            const Text('Ketentuan Ganti Baju', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          ]),
          const SizedBox(height: 10),
          for (final k in _ganti) _check(k, size: 18),
        ]),
      );

  Widget _fotoDigitalCard(StudioModel s) {
    final kuota = _pkg?.kuota ?? 0;
    Widget foto(double angle, Offset off) => Transform.translate(
          offset: off,
          child: Transform.rotate(
            angle: angle,
            child: Container(
              width: 70,
              height: 84,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(.15), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              clipBehavior: Clip.antiAlias,
              child: netImg(s.foto),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.pink,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.pinkBorder),
      ),
      child: Stack(children: [
        Positioned(right: 0, top: 0, child: Icon(Icons.auto_awesome, size: 36, color: AppTheme.red.withOpacity(.12))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11)),
              child: const Icon(Icons.photo_library_outlined, color: AppTheme.red, size: 19),
            ),
            const SizedBox(width: 10),
            const Expanded(
                child: Text('Foto Digital yang Kamu Dapatkan', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14))),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            SizedBox(
              width: 100,
              height: 100,
              child: Stack(alignment: Alignment.center, children: [
                foto(-.14, const Offset(-12, 0)),
                foto(.10, const Offset(10, 2)),
                foto(-.02, const Offset(0, -2)),
              ]),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$kuota foto digital',
                    style: const TextStyle(color: AppTheme.red, fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text('Pilih foto favorit melalui aplikasi. Hasil tersedia selama ${AppConstants.photoValidDays} hari.',
                    style: const TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.4)),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: Text(
                'Foto di luar kuota dapat dikenakan biaya tambahan'
                '${_pkg == null ? '' : ' (${rp(_pkg!.hargaTambahan)}/foto)'} sesuai ketentuan.',
                style: const TextStyle(fontSize: 12, color: Color(0xFF4A4144))),
          ),
        ]),
      ]),
    );
  }

  Widget _hargaCard(StudioModel s) {
    final multi = s.packages.length > 1;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Daftar Harga', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 2),
        const Text('Harga dihitung per orang sesuai jumlah peserta.', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
        const SizedBox(height: 12),
        if (s.packages.isEmpty) const Text('Belum ada paket.'),
        for (final p in s.packages)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _pkg = p),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: _pkg?.id == p.id ? AppTheme.pink : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _pkg?.id == p.id ? AppTheme.red : AppTheme.border, width: 1.5),
                ),
                child: Row(children: [
                  Expanded(
                      child: Text(multi ? '${p.nama} • ${p.durasi} menit' : _kapasitas,
                          style: const TextStyle(fontSize: 14, color: AppTheme.red))),
                  Text('${rp(p.harga)}/orang',
                      style: const TextStyle(color: AppTheme.red, fontWeight: FontWeight.w900, fontSize: 14)),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _jumlahCard() {
    final harga = _pkg?.harga ?? 0;
    final total = harga * _orang;
    Widget row(String l, String r, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(child: Text(l, style: TextStyle(color: bold ? AppTheme.ink : const Color(0xFF6B6165), fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
            Text(r, style: TextStyle(fontWeight: FontWeight.w800, fontSize: bold ? 15 : 14)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Jumlah Orang', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 14),
        Row(children: [
          _stepBtn(Icons.remove, _orang > _min ? () => setState(() => _orang--) : null, filled: false),
          Expanded(
            child: Column(children: [
              Text('$_orang', style: const TextStyle(color: AppTheme.red, fontSize: 28, fontWeight: FontWeight.w900, height: 1.1)),
              const Text('orang', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
            ]),
          ),
          _stepBtn(Icons.add, _orang < _max ? () => setState(() => _orang++) : null, filled: true),
        ]),
        const SizedBox(height: 14),
        const Divider(height: 1, color: AppTheme.border),
        const SizedBox(height: 8),
        row('Biaya per orang', rp(harga)),
        row('DP ${(AppConstants.dpPercent * 100).round()}%', rp(total * AppConstants.dpPercent)),
        const SizedBox(height: 4),
        const _Dashed(),
        const SizedBox(height: 6),
        Row(children: [
          const Expanded(child: Text('Total keseluruhan', style: TextStyle(fontWeight: FontWeight.w800))),
          Text(rp(total), style: const TextStyle(color: AppTheme.red, fontSize: 18, fontWeight: FontWeight.w900)),
        ]),
      ]),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback? onTap, {required bool filled}) => Material(
        color: filled ? (onTap == null ? AppTheme.red.withOpacity(.4) : AppTheme.red) : AppTheme.bg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: filled ? Colors.white : (onTap == null ? AppTheme.muted : AppTheme.ink)),
          ),
        ),
      );
}

/// Garis putus-putus tipis.
class _Dashed extends StatelessWidget {
  const _Dashed();
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
        final n = (c.maxWidth / 8).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(n, (_) => Container(width: 4, height: 1, color: AppTheme.pinkBorder)),
        );
      });
}
