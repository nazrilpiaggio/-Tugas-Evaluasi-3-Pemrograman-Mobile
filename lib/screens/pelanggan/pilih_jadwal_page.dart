import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/studio_model.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/custom_button.dart';
import 'konfirmasi_booking_page.dart';

class PilihJadwalPage extends StatefulWidget {
  final StudioModel studio;
  final PackageModel paket;
  final int jumlah;
  const PilihJadwalPage({super.key, required this.studio, required this.paket, required this.jumlah});
  @override
  State<PilihJadwalPage> createState() => _PilihJadwalPageState();
}

class _PilihJadwalPageState extends State<PilihJadwalPage> {
  final DateTime _besok = DateTime.now().add(const Duration(days: 1));
  late DateTime _tgl = _besok;
  String? _waktu;
  Set<String> _booked = {};
  bool _loading = true;
  String _fmt(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _booked = await DbService.bookedTimes(widget.studio.id, _fmt(_tgl));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memuat jadwal: $e')));
    }
    if (_booked.contains(_waktu)) _waktu = null;
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _kalender() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tgl,
      firstDate: _besok,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) {
      _tgl = d;
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = List.generate(14, (i) => _besok.add(Duration(days: i)));
    return Scaffold(
      appBar: AppBar(title: const Text('Pilih Jadwal')),
      body: ResponsiveHelper.center(SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Pilih Tanggal', style: TextStyle(fontWeight: FontWeight.bold)),
            TextButton.icon(onPressed: _kalender, icon: const Icon(Icons.calendar_month), label: const Text('Buka Kalender')),
          ]),
          SizedBox(
            height: 76,
            child: ScrollConfiguration(
              // agar bisa digeser dengan mouse di Chrome/desktop
              behavior: ScrollConfiguration.of(context).copyWith(
                  dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad}),
              child: ListView(scrollDirection: Axis.horizontal, children: days.map((d) {
                final sel = _fmt(d) == _fmt(_tgl);
                return GestureDetector(
                  onTap: () { _tgl = d; _load(); },
                  child: Container(
                    width: 56, margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(color: sel ? AppTheme.red : Colors.white, borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(DateFormat('E').format(d), style: TextStyle(fontSize: 12, color: sel ? Colors.white : Colors.grey)),
                      Text('${d.day}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black)),
                      Text(DateFormat('MMM').format(d), style: TextStyle(fontSize: 11, color: sel ? Colors.white : Colors.grey)),
                    ]),
                  ),
                );
              }).toList()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Tanggal dipilih: ${DateFormat('EEEE, dd MMMM yyyy').format(_tgl)}',
                style: const TextStyle(color: AppTheme.red, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 20),
          const Text('Pilih Waktu', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else Wrap(spacing: 8, runSpacing: 8, children: AppConstants.jamSesi.map((j) {
            final used = _booked.contains(j);
            return ChoiceChip(
              label: Text(used ? '$j (penuh)' : j),
              selected: _waktu == j,
              selectedColor: AppTheme.red,
              checkmarkColor: Colors.white,
              labelStyle: TextStyle(color: _waktu == j ? Colors.white : (used ? Colors.grey : Colors.black)),
              onSelected: used ? null : (_) => setState(() => _waktu = j),
            );
          }).toList()),
          const SizedBox(height: 24),
          CustomButton(
            label: 'Lanjutkan',
            onPressed: _waktu == null ? null : () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => KonfirmasiBookingPage(studio: widget.studio, paket: widget.paket,
                    jumlah: widget.jumlah, tanggal: _fmt(_tgl), waktu: _waktu!))),
          ),
        ]),
      )),
    );
  }
}
