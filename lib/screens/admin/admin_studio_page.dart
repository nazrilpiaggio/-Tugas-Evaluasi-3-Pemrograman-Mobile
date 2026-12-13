import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/studio_model.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/studio_card.dart';
import '../../widgets/vs_app_bar.dart';
import 'edit_studio_page.dart';
import 'tambah_studio_page.dart';

class AdminStudioPage extends StatefulWidget {
  const AdminStudioPage({super.key});
  @override
  State<AdminStudioPage> createState() => _AdminStudioPageState();
}

class _AdminStudioPageState extends State<AdminStudioPage> {
  late Future<List<StudioModel>> _f = DbService.studios(onlyActive: false);
  void _reload() => setState(() => _f = DbService.studios(onlyActive: false));

  Future<void> _tambah() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const TambahStudioPage()));
    _reload();
  }

  Future<void> _edit(StudioModel st) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EditStudioPage(studio: st)));
    _reload();
  }

  // tombol merah "+ Tambah" di pojok kanan atas
  Widget _tombolTambah() => Material(
        color: AppTheme.red,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _tambah,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text('+ Tambah', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
          ),
        ),
      );

  Widget _kartu(StudioModel st) {
    final aktif = st.status == 'active';
    return GestureDetector(
      onTap: () => _edit(st),
      child: Container(
        height: 92,
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
        child: Stack(fit: StackFit.expand, children: [
          netImg(st.foto),
          // gradasi gelap di bawah supaya tulisan putih terbaca
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black.withOpacity(.65)],
              ),
            ),
          ),
          // tombol Edit
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.edit_outlined, size: 12, color: AppTheme.red),
                SizedBox(width: 4),
                Text('Edit', style: TextStyle(color: AppTheme.red, fontSize: 12, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
          // nama + tagline
          Positioned(
            left: 14,
            bottom: 10,
            right: 90,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(st.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
              if ((st.tagline ?? '').isNotEmpty)
                Text(st.tagline!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
          // chip Aktif / Nonaktif
          Positioned(
            right: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: aktif ? const Color(0xFFD1FAE5) : const Color(0xFFEEEAEA),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(aktif ? 'Aktif' : 'Nonaktif',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: aktif ? const Color(0xFF047857) : const Color(0xFF7A7174))),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: vsAppBar(context, 'Kelola Studio', trailing: _tombolTambah()),
        body: FutureBuilder<List<StudioModel>>(
          future: _f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
            if (s.data!.isEmpty) return const Center(child: Text('Belum ada studio.'));
            return ResponsiveHelper.center(ListView(
              padding: const EdgeInsets.all(16),
              children: s.data!.map(_kartu).toList(),
            ));
          },
        ),
      );
}
