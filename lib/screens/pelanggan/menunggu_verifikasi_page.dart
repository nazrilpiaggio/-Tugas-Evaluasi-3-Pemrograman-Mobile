import 'dart:async';
import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/firebase_service.dart';
import '../../widgets/custom_button.dart';
import 'detail_foto_page.dart';

void _keBeranda(BuildContext c) => Navigator.of(c).popUntil((r) => r.isFirst);

/// Layar tunggu setelah pelunasan dikirim. Mengecek status ke admin setiap beberapa detik.
class MenungguVerifikasiPage extends StatefulWidget {
  final String bookingId;
  const MenungguVerifikasiPage({super.key, required this.bookingId});
  @override
  State<MenungguVerifikasiPage> createState() => _MenungguVerifikasiPageState();
}

class _MenungguVerifikasiPageState extends State<MenungguVerifikasiPage> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _cek();
    _t = Timer.periodic(const Duration(seconds: 3), (_) => _cek());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _cek() async {
    try {
      final b = await DbService.booking(widget.bookingId);
      if (!mounted) return;
      if (b.lunas) {
        _t?.cancel();
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => PembayaranLunasPage(bookingId: widget.bookingId)));
      } else if (!b.pelunasanPending) {
        // ditolak admin -> kembali supaya pelanggan bisa memilih/bayar ulang
        _t?.cancel();
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pelunasan belum dapat diverifikasi. Silakan kirim ulang bukti.')));
        _keBeranda(context);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _keBeranda(context);
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                        color: AppTheme.pink, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppTheme.pinkBorder)),
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: CircularProgressIndicator(strokeWidth: 3, color: AppTheme.red, backgroundColor: AppTheme.pinkBorder),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text('Menunggu Verifikasi', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  const Text('Admin sedang memverifikasi pembayaranmu.',
                      textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 14)),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () => _keBeranda(context),
                    style: TextButton.styleFrom(foregroundColor: AppTheme.muted),
                    child: const Text('Kembali ke Beranda'),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Muncul sekali saat pelunasan baru saja terverifikasi.
class PembayaranLunasPage extends StatelessWidget {
  final String bookingId;
  const PembayaranLunasPage({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _keBeranda(context);
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Center(
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD3F7E4),
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(color: const Color(0xFF8FE3B8)),
                        ),
                        child: const Icon(Icons.check_rounded, size: 40, color: Color(0xFF0B9A5B)),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text('Pembayaran Lunas',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    const Text('Pelunasan terverifikasi. Foto kamu siap diunduh!',
                        textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 14)),
                    const SizedBox(height: 26),
                    CustomButton(
                      label: 'Lihat Foto Final',
                      onPressed: () => Navigator.pushReplacement(
                          context, MaterialPageRoute(builder: (_) => DetailFotoPage(bookingId: bookingId))),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 54,
                      child: OutlinedButton(
                        onPressed: () => _keBeranda(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.red,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppTheme.red),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                        child: const Text('Kembali ke Beranda', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
