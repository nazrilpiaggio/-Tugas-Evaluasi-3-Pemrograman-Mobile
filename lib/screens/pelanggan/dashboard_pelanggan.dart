import 'package:flutter/material.dart';
import '../../widgets/pelanggan_nav_bar.dart';
import 'foto_saya_page.dart';
import 'katalog_studio_page.dart';
import 'status_booking_page.dart';

class DashboardPelanggan extends StatefulWidget {
  const DashboardPelanggan({super.key});
  @override
  State<DashboardPelanggan> createState() => _DashboardPelangganState();
}

class _DashboardPelangganState extends State<DashboardPelanggan> {
  int _i = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: [
          KatalogStudioPage(onGoTab: (v) => setState(() => _i = v)),
          StatusBookingPage(onPesanBaru: () => setState(() => _i = 0)),
          const FotoSayaPage(),
        ][_i],
        bottomNavigationBar: PelangganNavBar(selected: _i, onTap: (v) => setState(() => _i = v)),
      );
}
