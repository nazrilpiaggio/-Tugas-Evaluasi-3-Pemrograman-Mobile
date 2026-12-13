import 'package:flutter/material.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/booking_history_model.dart';
import '../../services/booking_history_service.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/catatan_sheet.dart';
import '../../widgets/vs_app_bar.dart';

/// Riwayat Booking: CRUD pada penyimpanan internal (SQLite).
///  - Create : otomatis saat booking dikonfirmasi, atau tombol "Impor dari server"
///  - Read   : halaman ini (BookingHistoryService.readAll)
///  - Update : ubah catatan (BookingHistoryService.updateCatatan)
///  - Delete : hapus satu / hapus semua riwayat
class RiwayatBookingPage extends StatefulWidget {
  const RiwayatBookingPage({super.key});
  @override
  State<RiwayatBookingPage> createState() => _RiwayatBookingPageState();
}

class _RiwayatBookingPageState extends State<RiwayatBookingPage> {
  late Future<List<BookingHistoryModel>> _f = BookingHistoryService.readAll();
  void _reload() {
    setState(() {
      _f = BookingHistoryService.readAll();
    });
  }

  void _snack(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2)));

  String _err(Object e) => 'Gagal memuat: $e';

  Future<void> _impor() async {
    try {
      final dariServer = await DbService.myBookings();
      final baru = await BookingHistoryService.importFromServer(dariServer);
      _reload();
      _snack(baru == 0 ? 'Tidak ada booking baru untuk diimpor' : '$baru booking disimpan ke riwayat');
    } catch (e) {
      _snack('Gagal mengimpor: $e');
    }
  }

  Future<void> _ubahCatatan(BookingHistoryModel h) async {
    final v = await showCatatanSheet(context,
        title: 'Catatan Booking', hint: 'Mis. konsep foto, tema baju, request khusus', initial: h.catatan);
    if (v == null) return;
    try {
      await BookingHistoryService.updateCatatan(h.id!, v);
      _reload();
      _snack('Catatan diperbarui');
    } catch (e) {
      _snack('Gagal menyimpan: $e');
    }
  }

  Future<void> _hapus(BookingHistoryModel h) async {
    final ok = await konfirmasiHapus(context,
        judul: 'Hapus riwayat?', isi: 'Riwayat ${h.studioNama} (${tglIndo(h.tanggal)}) dihapus dari perangkat ini. Data booking di server tidak terpengaruh.');
    if (!ok) return;
    try {
      await BookingHistoryService.delete(h.id!);
      _reload();
      _snack('Riwayat dihapus');
    } catch (e) {
      _snack('Gagal menghapus: $e');
    }
  }

  Future<void> _hapusSemua() async {
    final ok = await konfirmasiHapus(context,
        judul: 'Hapus semua riwayat?', isi: 'Seluruh riwayat di perangkat ini akan dihapus. Data booking di server tidak terpengaruh.');
    if (!ok) return;
    try {
      await BookingHistoryService.deleteAll();
      _reload();
      _snack('Semua riwayat dihapus');
    } catch (e) {
      _snack('Gagal menghapus: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: vsAppBar(
          context,
          'Riwayat Booking',
          trailing: PopupMenuButton<String>(
            tooltip: 'Menu',
            icon: const Icon(Icons.more_vert_rounded, color: AppTheme.red),
            onSelected: (v) => v == 'impor' ? _impor() : _hapusSemua(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'impor', child: Text('Impor dari server')),
              PopupMenuItem(value: 'hapus', child: Text('Hapus semua')),
            ],
          ),
        ),
        body: ResponsiveHelper.center(
          FutureBuilder<List<BookingHistoryModel>>(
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

  Widget _kosong() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.history_rounded, size: 56, color: AppTheme.muted),
            const SizedBox(height: 12),
            const Text('Belum ada riwayat', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            const Text('Riwayat tersimpan otomatis saat kamu mengonfirmasi booking.',
                textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted)),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _impor,
              icon: const Icon(Icons.cloud_download_outlined),
              label: const Text('Impor dari server'),
            ),
          ]),
        ),
      );

  Widget _baris(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(children: [
          Icon(i, size: 15, color: AppTheme.muted),
          const SizedBox(width: 6),
          Expanded(child: Text(t, style: const TextStyle(fontSize: 13, color: Color(0xFF4A4144)))),
        ]),
      );

  Widget _kartu(BookingHistoryModel h) => Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(h.studioNama, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              if (h.paketNama.isNotEmpty)
                Text(h.paketNama, style: const TextStyle(color: AppTheme.red, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              _baris(Icons.event_outlined, '${tglIndo(h.tanggal)}, ${h.waktu}'),
              _baris(Icons.group_outlined, '${h.jumlah} orang'),
              _baris(Icons.payments_outlined, rp(h.total)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppTheme.pink, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  h.catatan.isEmpty ? 'Belum ada catatan' : h.catatan,
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: h.catatan.isEmpty ? FontStyle.italic : FontStyle.normal,
                    color: h.catatan.isEmpty ? AppTheme.muted : AppTheme.ink,
                  ),
                ),
              ),
            ]),
          ),
          Column(children: [
            IconButton(
              tooltip: 'Ubah catatan',
              visualDensity: VisualDensity.compact,
              onPressed: () => _ubahCatatan(h),
              icon: const Icon(Icons.edit_outlined, color: AppTheme.red, size: 20),
            ),
            IconButton(
              tooltip: 'Hapus riwayat',
              visualDensity: VisualDensity.compact,
              onPressed: () => _hapus(h),
              icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.muted, size: 20),
            ),
          ]),
        ]),
      );
}
