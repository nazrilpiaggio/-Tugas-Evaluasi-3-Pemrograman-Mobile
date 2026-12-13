import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/studio_model.dart';
import '../../services/firebase_service.dart';
import '../../services/storage_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/vs_app_bar.dart';

// satu baris di "Daftar Harga": dari berapa orang, sampai berapa orang, harga per orang
class _Tier {
  final String? packageId; // null = tier baru
  final TextEditingController dari, sampai, harga;
  _Tier({this.packageId, String d = '', String s = '', String h = ''})
      : dari = TextEditingController(text: d),
        sampai = TextEditingController(text: s),
        harga = TextEditingController(text: h);
}

/// Form studio. Kalau [studio] diisi berarti mode edit (dipakai EditStudioPage).
class TambahStudioPage extends StatefulWidget {
  final StudioModel? studio;
  const TambahStudioPage({super.key, this.studio});
  @override
  State<TambahStudioPage> createState() => _TambahStudioPageState();
}

class _TambahStudioPageState extends State<TambahStudioPage> {
  late final _nama = TextEditingController(text: widget.studio?.nama);
  late final _tagline = TextEditingController(text: widget.studio?.tagline);
  late final _desk = TextEditingController(text: widget.studio?.deskripsi);
  late final _foto = TextEditingController(text: widget.studio?.foto);
  late final PackageModel? _p = (widget.studio?.packages.isNotEmpty ?? false) ? widget.studio!.packages.first : null;
  late final _kuota = TextEditingController(text: '${_p?.kuota ?? 15}');
  late final _durasi = TextEditingController(text: '${_p?.durasi ?? 30}');
  late final _tambahan = TextEditingController(text: '${_p?.hargaTambahan.round() ?? 10000}');
  late bool _aktif = (widget.studio?.status ?? 'active') == 'active';

  final List<TextEditingController> _benefit = [];
  final List<_Tier> _tier = [];
  final List<String> _hapusPaket = []; // id paket yang dihapus admin
  bool _loading = false, _uploadFoto = false;

  @override
  void initState() {
    super.initState();
    final s = widget.studio;

    // benefit diambil dari kolom fasilitas; kalau kosong pakai teks benefit di paket
    var daftar = s?.fasilitas ?? <String>[];
    if (daftar.isEmpty && (_p?.benefit ?? '').isNotEmpty) {
      daftar = _p!.benefit.split('\n').where((e) => e.trim().isNotEmpty).toList();
    }
    for (final b in daftar) {
      _benefit.add(TextEditingController(text: b));
    }

    // setiap paket = satu tier harga, jumlah orangnya dibaca dari namanya, mis. "2–4 orang"
    for (final p in s?.packages ?? <PackageModel>[]) {
      final cocok = RegExp(r'(\d+)\D+(\d+)').firstMatch(p.nama);
      _tier.add(_Tier(
        packageId: p.id,
        d: cocok?.group(1) ?? '${s?.minOrang ?? 1}',
        s: cocok?.group(2) ?? '${s?.maxOrang ?? 4}',
        h: '${p.harga.round()}',
      ));
    }
    if (_tier.isEmpty) _tier.add(_Tier(d: '1', s: '4', h: '50000'));
  }

  void _pesan(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _pilihFoto() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (f == null) return;
    setState(() => _uploadFoto = true);
    try {
      _foto.text = await StorageService.uploadStudioImage(f);
    } catch (e) {
      _pesan('Gagal mengunggah foto: $e');
    }
    if (mounted) setState(() => _uploadFoto = false);
  }

  Future<void> _simpan() async {
    if (_nama.text.trim().isEmpty) {
      _pesan('Nama studio wajib diisi');
      return;
    }
    final kuota = int.tryParse(_kuota.text);
    final durasi = int.tryParse(_durasi.text);
    final tambahan = double.tryParse(_tambahan.text);
    if (kuota == null || durasi == null || tambahan == null) {
      _pesan('Kuota, durasi, dan harga foto tambahan harus berupa angka');
      return;
    }

    final benefit = _benefit.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();

    // ubah setiap tier jadi satu paket
    final paket = <Map<String, dynamic>>[];
    var minOrang = 9999, maxOrang = 0;
    for (final t in _tier) {
      final dari = int.tryParse(t.dari.text);
      final sampai = int.tryParse(t.sampai.text);
      final harga = double.tryParse(t.harga.text);
      if (dari == null || sampai == null || harga == null || dari < 1 || sampai < dari || harga <= 0) {
        _pesan('Cek lagi daftar harga: jumlah orang dan harganya harus benar');
        return;
      }
      if (dari < minOrang) minOrang = dari;
      if (sampai > maxOrang) maxOrang = sampai;
      paket.add({
        'package_id': t.packageId,
        'nama_paket': '$dari–$sampai orang',
        'durasi': durasi,
        'harga': harga,
        'kuota_foto': kuota,
        'harga_foto_tambahan': tambahan,
        'benefit': benefit.join('\n'),
      });
    }

    setState(() => _loading = true);
    try {
      await DbService.simpanStudio(
        studioId: widget.studio?.id,
        studio: {
          'nama_studio': _nama.text.trim(),
          'tagline': _tagline.text.trim(),
          'deskripsi': _desk.text.trim(),
          'foto_studio': _foto.text.trim().isEmpty ? null : _foto.text.trim(),
          'status': _aktif ? 'active' : 'inactive',
          'fasilitas': benefit,
          'min_orang': minOrang,
          'max_orang': maxOrang,
        },
        paket: paket,
        hapusPaket: _hapusPaket,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _pesan('Gagal: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------- potongan tampilan ----------

  static const _isiField = Color(0xFFF8F4F4);

  Widget _kartu(String judul, List<Widget> isi, {Widget? aksi}) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(judul,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppTheme.muted)),
            ),
            if (aksi != null) aksi,
          ]),
          const SizedBox(height: 12),
          ...isi,
        ]),
      );

  // tombol kecil pink: "+ Tambah" / "+ Tier"
  Widget _tombolKecil(String teks, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.pink,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.pinkBorder),
          ),
          child: Text(teks, style: const TextStyle(color: AppTheme.red, fontSize: 11, fontWeight: FontWeight.w800)),
        ),
      );

  InputDecoration _dekor({String? hint, String? prefix, String? suffix}) => InputDecoration(
        hintText: hint,
        prefixText: prefix,
        suffixText: suffix,
        hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13),
        filled: true,
        fillColor: _isiField,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.red)),
      );

  // label kecil di atas kolom input
  Widget _field(String label, TextEditingController c,
      {int maxLines = 1, TextInputType? tipe, String? hint, void Function(String)? onChanged}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF4A4144))),
        const SizedBox(height: 6),
        TextField(
          controller: c,
          maxLines: maxLines,
          minLines: maxLines,
          keyboardType: tipe,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 14),
          decoration: _dekor(hint: hint),
        ),
      ]),
    );
  }

  Widget _fotoStudio() {
    final url = _foto.text.trim();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Foto Studio', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF4A4144))),
      const SizedBox(height: 6),
      GestureDetector(
        onTap: _uploadFoto ? null : _pilihFoto, // ketuk gambar untuk ganti dari galeri
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 92,
            width: double.infinity,
            child: Stack(fit: StackFit.expand, children: [
              url.isEmpty
                  ? Container(color: const Color(0xFFEFE7E8), child: const Icon(Icons.photo_camera, color: AppTheme.muted))
                  : Image.network(url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: const Color(0xFFEFE7E8), child: const Icon(Icons.broken_image, color: AppTheme.muted))),
              if (_uploadFoto) Container(color: Colors.black26, child: const Center(child: CircularProgressIndicator())),
              Positioned(
                right: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.photo_camera_outlined, size: 14, color: AppTheme.red),
                ),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _foto,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 13),
        decoration: _dekor(hint: 'https://...'),
      ),
      const SizedBox(height: 4),
    ]);
  }

  Widget _barisBenefit(int i) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
        decoration: BoxDecoration(
          color: _isiField,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(children: [
          const CircleAvatar(radius: 2.5, backgroundColor: AppTheme.red),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _benefit[i],
              maxLines: null,
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                  hintText: 'Tulis benefit...', border: InputBorder.none, isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 10)),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 16, color: AppTheme.muted),
            onPressed: () => setState(() => _benefit.removeAt(i)),
          ),
        ]),
      );

  // kolom angka kecil untuk tier harga
  Widget _kolomKecil(TextEditingController c, {String? prefix, String? suffix, TextAlign align = TextAlign.center}) =>
      TextField(
        controller: c,
        keyboardType: TextInputType.number,
        textAlign: align,
        onChanged: (_) => setState(() {}), // supaya hitungan total langsung berubah
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          prefixText: prefix,
          suffixText: suffix,
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppTheme.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppTheme.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppTheme.red)),
        ),
      );

  Widget _barisTier(int i) {
    final t = _tier[i];
    final sampai = int.tryParse(t.sampai.text);
    final harga = double.tryParse(t.harga.text);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 10, 4, 8),
      decoration: BoxDecoration(
        color: _isiField,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SizedBox(width: 38, child: _kolomKecil(t.dari)),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 5), child: Text('–')),
          SizedBox(width: 38, child: _kolomKecil(t.sampai)),
          const SizedBox(width: 6),
          const Text('orang', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          Expanded(child: _kolomKecil(t.harga, prefix: 'Rp', suffix: '/org', align: TextAlign.right)),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 16, color: AppTheme.muted),
            onPressed: _tier.length == 1
                ? null
                : () => setState(() {
                      if (t.packageId != null) _hapusPaket.add(t.packageId!);
                      _tier.removeAt(i);
                    }),
          ),
        ]),
        // hitung otomatis total kalau grupnya penuh
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 2),
          child: Text(
            (sampai == null || harga == null) ? 'Isi jumlah orang dan harga' : '$sampai orang × ${rp(harga)} = ${rp(sampai * harga)}',
            style: const TextStyle(fontSize: 11, color: AppTheme.muted),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.studio != null;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: vsAppBar(context, edit ? 'Edit Studio' : 'Tambah Studio'),
      bottomNavigationBar: Container(
        color: AppTheme.bg,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: CustomButton(label: edit ? 'Simpan Perubahan' : 'Simpan Studio', loading: _loading, onPressed: _simpan),
          ),
        ),
      ),
      body: ResponsiveHelper.center(ListView(padding: const EdgeInsets.all(16), children: [
        _kartu('INFORMASI STUDIO', [
          _field('Nama Studio', _nama, hint: 'Nama studio'),
          _field('Konsep / Tagline', _tagline, hint: 'Contoh: Hangat & Natural'),
          _field('Deskripsi', _desk, maxLines: 3, hint: 'Ceritakan tentang studio ini'),
          _fotoStudio(),
          Row(children: [
            const Expanded(child: Text('Studio aktif', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
            Switch(value: _aktif, activeColor: AppTheme.red, onChanged: (v) => setState(() => _aktif = v)),
          ]),
        ]),
        _kartu('PENGATURAN PAKET', [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _field('Kuota Foto', _kuota, tipe: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(child: _field('Durasi (menit)', _durasi, tipe: TextInputType.number)),
          ]),
          _field('Harga Foto Tambahan (Rp)', _tambahan, tipe: TextInputType.number),
        ]),
        _kartu(
          'BENEFIT',
          [
            if (_benefit.isEmpty)
              const Text('Belum ada benefit.', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            for (var i = 0; i < _benefit.length; i++) _barisBenefit(i),
          ],
          aksi: _tombolKecil('+ Tambah', () => setState(() => _benefit.add(TextEditingController()))),
        ),
        _kartu(
          'DAFTAR HARGA',
          [for (var i = 0; i < _tier.length; i++) _barisTier(i)],
          aksi: _tombolKecil('+ Tier', () => setState(() => _tier.add(_Tier(d: '1', s: '4')))),
        ),
        const SizedBox(height: 8),
      ])),
    );
  }
}
