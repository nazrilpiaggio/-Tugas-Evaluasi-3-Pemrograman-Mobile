import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/studio_model.dart';
import '../../models/user_model.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/studio_card.dart';
import 'detail_studio_page.dart';
import 'profile_page.dart';

/// Beranda pelanggan: header merah + katalog studio berbentuk kartu.
class KatalogStudioPage extends StatefulWidget {
  /// Dipanggil bila dari halaman Profil pelanggan memilih tab lain.
  final ValueChanged<int>? onGoTab;
  const KatalogStudioPage({super.key, this.onGoTab});
  @override
  State<KatalogStudioPage> createState() => _KatalogStudioPageState();
}

class _KatalogStudioPageState extends State<KatalogStudioPage> {
  late final Future<UserModel?> _user = DbService.profile();
  late final Future<List<StudioModel>> _studios = DbService.studios();

  Future<void> _bukaProfil() async {
    final tab = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
    if (tab != null) widget.onGoTab?.call(tab);
  }

  String _namaDepan(UserModel? u) {
    final n = (u?.nama ?? '').trim();
    return n.isEmpty ? 'Sahabat' : n.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.bg,
        body: ResponsiveHelper.center(
          FutureBuilder<List<StudioModel>>(
            future: _studios,
            builder: (c, s) {
              final Widget isi;
              if (s.connectionState != ConnectionState.done) {
                isi = const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()));
              } else if (s.hasError) {
                isi = SliverFillRemaining(hasScrollBody: false, child: Center(child: Text('Gagal memuat: ${s.error}')));
              } else if (s.data!.isEmpty) {
                isi = const SliverFillRemaining(hasScrollBody: false, child: Center(child: Text('Belum ada studio.')));
              } else {
                final list = s.data!;
                isi = SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: ResponsiveHelper.gridCount(c),
                        mainAxisSpacing: 14, crossAxisSpacing: 14, childAspectRatio: .78),
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => StudioCard(
                          studio: list[i],
                          onTap: () => Navigator.push(
                              c, MaterialPageRoute(builder: (_) => DetailStudioPage(studio: list[i])))),
                      childCount: list.length,
                    ),
                  ),
                );
              }
              return CustomScrollView(slivers: [
                SliverToBoxAdapter(child: _header()),
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 22, 20, 12),
                    child: Text('Studio Kami', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                ),
                isi,
              ]);
            },
          ),
          maxWidth: ResponsiveHelper.contentMaxWidth,
        ),
      );

  Widget _header() => Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFFE8192C), Color(0xFFFF3347)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
          boxShadow: [BoxShadow(color: AppTheme.red.withOpacity(.25), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          Positioned(right: -40, top: -40, child: _ring(150, .10)),
          Positioned(right: 20, top: 10, child: _ring(90, .08)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: FutureBuilder<UserModel?>(
                    future: _user,
                    builder: (_, u) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('VISUAL SPACE',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 2.5)),
                      const SizedBox(height: 14),
                      Text('Halo, ${_namaDepan(u.data)}!',
                          style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text('Siap bikin kenangan baru hari ini?',
                          style: TextStyle(color: Colors.white.withOpacity(.85), fontSize: 14)),
                    ]),
                  ),
                ),
                Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 3,
                  shadowColor: Colors.black26,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _bukaProfil,
                    child: const SizedBox(width: 48, height: 48, child: Icon(Icons.person_outline_rounded, color: AppTheme.red, size: 26)),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      );

  Widget _ring(double size, double opacity) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(opacity), width: 14)),
      );
}
