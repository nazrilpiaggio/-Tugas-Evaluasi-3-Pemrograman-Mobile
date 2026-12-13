import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/favorite_model.dart';
import '../../services/favorite_service.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/catatan_sheet.dart';
import '../../widgets/studio_card.dart';
import '../../widgets/vs_app_bar.dart';
import 'detail_studio_page.dart';

/// Studio Favorit: CRUD pada penyimpanan internal (SQLite).
///  - Create : tombol hati di halaman Detail Studio (FavoriteService.toggle / create)
///  - Read   : halaman ini (FavoriteService.readAll)
///  - Update : ubah catatan favorit (FavoriteService.updateCatatan)
///  - Delete : hapus dari favorit (FavoriteService.delete)
class StudioFavoritPage extends StatefulWidget {
  const StudioFavoritPage({super.key});
  @override
  State<StudioFavoritPage> createState() => _StudioFavoritPageState();
}

class _StudioFavoritPageState extends State<StudioFavoritPage> {
  late Future<List<FavoriteModel>> _f = FavoriteService.readAll();
  void _reload() {
    setState(() {
      _f = FavoriteService.readAll();
    });
  }

  void _snack(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2)));

  String _err(Object e) => 'Gagal memuat: $e';

  Future<void> _ubahCatatan(FavoriteModel f) async {
    final v = await showCatatanSheet(context,
        title: 'Catatan untuk ${f.nama}', hint: 'Mis. cocok untuk foto keluarga', initial: f.catatan);
    if (v == null) return;
    try {
      await FavoriteService.updateCatatan(f.id!, v);
      _reload();
      _snack('Catatan diperbarui');
    } catch (e) {
      _snack('Gagal menyimpan: $e');
    }
  }

  Future<void> _hapus(FavoriteModel f) async {
    final ok = await konfirmasiHapus(context, judul: 'Hapus dari favorit?', isi: '${f.nama} akan dihapus dari daftar favorit.');
    if (!ok) return;
    try {
      await FavoriteService.delete(f.id!);
      _reload();
      _snack('Dihapus dari favorit');
    } catch (e) {
      _snack('Gagal menghapus: $e');
    }
  }

  /// Membuka detail studio (data studio terbaru diambil dari Supabase).
  Future<void> _buka(FavoriteModel f) async {
    try {
      final semua = await DbService.studios();
      final i = semua.indexWhere((s) => s.id == f.studioId);
      if (i < 0) {
        _snack('Studio ini sudah tidak tersedia');
        return;
      }
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => DetailStudioPage(studio: semua[i])));
      _reload(); // status hati bisa berubah di halaman detail
    } catch (e) {
      _snack('Gagal membuka studio: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: vsAppBar(context, 'Studio Favorit'),
        body: ResponsiveHelper.center(
          FutureBuilder<List<FavoriteModel>>(
            future: _f,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
              if (s.hasError) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_err(s.error!), textAlign: TextAlign.center)));
              final list = s.data!;
              if (list.isEmpty) return _kosong();
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _kartu(list[i]),
              );
            },
          ),
        ),
      );

  Widget _kosong() => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.favorite_border_rounded, size: 56, color: AppTheme.muted),
            SizedBox(height: 12),
            Text('Belum ada studio favorit', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            SizedBox(height: 4),
            Text('Buka detail studio lalu tekan ikon hati untuk menyimpannya di sini.',
                textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted)),
          ]),
        ),
      );

  Widget _kartu(FavoriteModel f) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _buka(f),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(width: 84, height: 84, child: netImg(f.foto)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(f.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                  if (f.tagline.isNotEmpty)
                    Text(f.tagline, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.red, fontSize: 12, fontWeight: FontWeight.w700)),
                  if (f.alamat.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(f.alamat, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    f.catatan.isEmpty ? 'Belum ada catatan' : f.catatan,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontStyle: f.catatan.isEmpty ? FontStyle.italic : FontStyle.normal,
                      color: f.catatan.isEmpty ? AppTheme.muted : const Color(0xFF4A4144),
                    ),
                  ),
                ]),
              ),
              Column(children: [
                IconButton(
                  tooltip: 'Ubah catatan',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _ubahCatatan(f),
                  icon: const Icon(Icons.edit_outlined, color: AppTheme.red, size: 20),
                ),
                IconButton(
                  tooltip: 'Hapus dari favorit',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _hapus(f),
                  icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.muted, size: 20),
                ),
              ]),
            ]),
          ),
        ),
      );
}
