import 'package:flutter/material.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/studio_card.dart' show netImg;
import '../../widgets/vs_app_bar.dart';
import 'detail_booking_admin_page.dart';

class KelolaBookingPage extends StatefulWidget {
  const KelolaBookingPage({super.key});
  @override
  State<KelolaBookingPage> createState() => _KelolaBookingPageState();
}

class _KelolaBookingPageState extends State<KelolaBookingPage> {
  late Future<List<Object>> _f = _load();
  String _filter = 'all', _q = '';

  // key = status di database, value = tulisan di chip
  final _daftarFilter = {'all': 'Semua', 'pending': 'Menunggu', 'confirmed': 'Aktif', 'completed': 'Selesai'};

  Future<List<Object>> _load() => Future.wait<Object>([DbService.allBookings(), DbService.bookingIdsWithPhotos()]);

  void _reload() => setState(() => _f = _load());

  Widget _kolomCari() => TextField(
        onChanged: (v) => setState(() => _q = v.toLowerCase()),
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Cari nama atau kode booking...',
          hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: AppTheme.muted, size: 22),
          filled: true,
          fillColor: const Color(0xFFF6F1F1),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
      );

  Widget _chipFilter(String key, String teks) {
    final dipilih = _filter == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filter = key),
        child: Container(
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: dipilih ? AppTheme.red : const Color(0xFFF3EDED),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(teks,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: dipilih ? Colors.white : AppTheme.muted)),
        ),
      ),
    );
  }

  Widget _kartu(BookingModel b, bool adaFoto) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            await Navigator.push(
                context, MaterialPageRoute(builder: (_) => DetailBookingAdminPage(bookingId: b.id)));
            _reload();
          },
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(width: 52, height: 52, child: netImg(b.studioFoto)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      KodeBadge(kodeBooking(b)),
                      StatusBookingChip(b, adaFoto: adaFoto),
                    ]),
                    const SizedBox(height: 6),
                    Text(b.customerNama.isEmpty ? '-' : b.customerNama,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(b.customerEmail, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                    const SizedBox(height: 2),
                    Text('${b.studioNama} · ${tglIndo(b.tanggal)} ${b.waktu} · ${b.jumlah} orang',
                        style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                  ]),
                ),
              ]),
            ),
            // bagian bawah kartu: total harga
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFFFDFAFA),
                border: Border(top: BorderSide(color: AppTheme.border)),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Total', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                Text(rp(b.total),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppTheme.red)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: vsAppBar(context, 'Kelola Booking'),
      body: ResponsiveHelper.center(Column(children: [
        // area putih: kolom cari + filter
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(children: [
            _kolomCari(),
            const SizedBox(height: 12),
            Row(children: [
              for (final e in _daftarFilter.entries) ...[
                _chipFilter(e.key, e.value),
                if (e.key != 'completed') const SizedBox(width: 8),
              ],
            ]),
          ]),
        ),
        const Divider(height: 1, color: AppTheme.border),
        Expanded(
          child: FutureBuilder<List<Object>>(
            future: _f,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));

              final semua = s.data![0] as List<BookingModel>;
              final adaFoto = s.data![1] as Set<String>;

              final list = semua.where((b) {
                final cocokStatus = _filter == 'all' || b.status == _filter;
                final cocokCari = _q.isEmpty ||
                    b.customerNama.toLowerCase().contains(_q) ||
                    kodeBooking(b).toLowerCase().contains(_q);
                return cocokStatus && cocokCari;
              }).toList();

              if (list.isEmpty) return const Center(child: Text('Tidak ada data.'));
              return ListView(
                padding: const EdgeInsets.all(16),
                children: list.map((b) => _kartu(b, adaFoto.contains(b.id))).toList(),
              );
            },
          ),
        ),
      ])),
    );
  }
}
