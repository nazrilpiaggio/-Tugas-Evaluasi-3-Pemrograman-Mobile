import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_theme.dart';
import '../services/firebase_service.dart';
import 'admin/dashboard_admin.dart';
import 'auth/login_page.dart';
import 'pelanggan/dashboard_pelanggan.dart';

Future<void> goHome(BuildContext context) async {
  final u = await DbService.profile();
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => u?.role == 'admin' ? const DashboardAdmin() : const DashboardPelanggan()),
      (_) => false);
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      if (Supabase.instance.client.auth.currentSession == null) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
      } else {
        goHome(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppTheme.red,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.camera_alt_rounded, size: 72, color: Colors.white),
            SizedBox(height: 12),
            Text('VISUAL SPACE', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 3)),
            Text('STUDIO', style: TextStyle(color: Colors.white70, letterSpacing: 6)),
          ]),
        ),
      );
}
