import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/pelanggan_nav_bar.dart';
import '../auth/login_page.dart';
import 'riwayat_booking_page.dart';
import 'studio_favorit_page.dart';

/// Halaman Profil. Dibuka dari ikon profil di Beranda.
/// Menutup halaman dengan hasil `int` = indeks tab yang ingin dibuka (1 Booking, 2 Foto Saya, 0 Beranda).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<({int booking, int foto, int sesi})> _statistik() async {
    final bookings = await DbService.myBookings();
    final sesi = bookings.where((b) => b.dpVerified).toList();
    var foto = 0;
    for (final BookingModel b in sesi) {
      foto += (await DbService.photos(b.id)).length;
    }
    return (booking: bookings.length, foto: foto, sesi: sesi.length);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: AppBar(
          title: const Text('Profil', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          shape: const Border(bottom: BorderSide(color: AppTheme.border)),
          leadingWidth: 64,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
            child: Material(
              color: AppTheme.pink,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppTheme.pinkBorder)),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.chevron_left_rounded, color: AppTheme.red, size: 28),
              ),
            ),
          ),
        ),
        bottomNavigationBar: PelangganNavBar(selected: null, onTap: (i) => Navigator.pop(context, i)),
        body: ResponsiveHelper.center(
          FutureBuilder<UserModel?>(
            future: DbService.profile(),
            builder: (c, s) {
              final u = s.data;
              final nama = (u?.nama ?? '').trim();
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
                child: Column(children: [
                  _avatar(nama),
                  const SizedBox(height: 14),
                  Text(nama.isEmpty ? '-' : nama, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text(u?.email ?? '', style: const TextStyle(color: AppTheme.muted, fontSize: 14)),
                  const SizedBox(height: 26),
                  FutureBuilder(
                    future: _statistik(),
                    builder: (_, st) {
                      final d = st.data;
                      return Row(children: [
                        Expanded(child: _stat(d?.booking, 'Booking')),
                        const SizedBox(width: 10),
                        Expanded(child: _stat(d?.foto, 'Foto')),
                        const SizedBox(width: 10),
                        Expanded(child: _stat(d?.sesi, 'Sesi')),
                      ]);
                    },
                  ),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                        color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.border)),
                    child: Column(children: [
                      _menu(Icons.calendar_today_outlined, 'Status Booking', () => Navigator.pop(c, 1)),
                      const Divider(height: 1, color: AppTheme.border),
                      _menu(Icons.history_rounded, 'Riwayat Booking',
                          () => Navigator.push(c, MaterialPageRoute(builder: (_) => const RiwayatBookingPage()))),
                      const Divider(height: 1, color: AppTheme.border),
                      _menu(Icons.favorite_border_rounded, 'Studio Favorit',
                          () => Navigator.push(c, MaterialPageRoute(builder: (_) => const StudioFavoritPage()))),
                      const Divider(height: 1, color: AppTheme.border),
                      _menu(Icons.image_outlined, 'Foto Saya', () => Navigator.pop(c, 2)),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    label: 'Keluar',
                    outlined: true,
                    onPressed: () async {
                      await AuthService.logout();
                      if (c.mounted) {
                        Navigator.pushAndRemoveUntil(c, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
                      }
                    },
                  ),
                ]),
              );
            },
          ),
          maxWidth: 600,
        ),
      );

  Widget _avatar(String nama) => Container(
        width: 76,
        height: 76,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: AppTheme.gradient,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: AppTheme.red.withOpacity(.28), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Text(nama.isEmpty ? '?' : nama[0].toUpperCase(),
            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
      );

  Widget _stat(int? v, String label) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.border)),
        child: Column(children: [
          Text('${v ?? 0}', style: const TextStyle(color: AppTheme.red, fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
        ]),
      );

  Widget _menu(IconData icon, String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppTheme.pink, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: AppTheme.red, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
          ]),
        ),
      );
}
