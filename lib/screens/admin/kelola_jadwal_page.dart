import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../config/app_constants.dart';
import '../../config/app_theme.dart';
import '../../models/studio_model.dart';
import '../../services/firebase_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/studio_card.dart';

/// Admin melihat jadwal per studio & tanggal, serta menutup/membuka jam tertentu.
class KelolaJadwalPage extends StatefulWidget {
  const KelolaJadwalPage({super.key});
  @override
  State<KelolaJadwalPage> createState() => _KelolaJadwalPageState();
}

class _KelolaJadwalPageState extends State<KelolaJadwalPage> {
  List<StudioModel> _studios = [];
  StudioModel? _studio;
  DateTime _tgl = DateTime.now();
  Map<String, String> _booked = {};
  Set<String> _closed = {};
  bool _loading = true, _busy = false;
  String get _tglStr => DateFormat('yyyy-MM-dd').format(_tgl);

  @override
  void initState() {
    super.initState();
    _init();
  }

  void _msg(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _init() async {
    try {
      _studios = await DbService.studios(onlyActive: false);
      if (_studios.isNotEmpty) _studio = _studios.first;
    } catch (e) {
      _msg('Gagal memuat studio: $e');
    }
    await _load();
  }

  Future<void> _load() async {
    if (_studio == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final r = await Future.wait([
        DbService.adminBookedSlots(_studio!.id, _tglStr),
        DbService.closedSlots(_studio!.id, _tglStr),
      ]);
      _booked = r[0] as Map<String, String>;
      _closed = r[1] as Set<String>;
    } catch (e) {
      _msg('Gagal memuat jadwal: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggle(String jam, bool tutup) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await DbService.setSlotClosed(_studio!.id, _tglStr, jam, tutup);
      await _load();
    } catch (e) {
      _msg('Gagal: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _kalender() async {
    final d = await showDatePicker(
      context: context, initialDate: _tgl,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) { _tgl = d; _load(); }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = List.generate(14, (i) => today.add(Duration(days: i)));
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Jadwal')),
      body: ResponsiveHelper.center(Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: DropdownButtonFormField<StudioModel>(
            value: _studio,
            decoration: const InputDecoration(labelText: 'Studio'),
            items: _studios.map((s) => DropdownMenuItem(value: s, child: Text(s.nama))).toList(),
            onChanged: (v) { _studio = v; _load(); },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(DateFormat('EEEE, dd MMMM yyyy').format(_tgl), style: const TextStyle(fontWeight: FontWeight.bold)),
            TextButton.icon(onPressed: _kalender, icon: const Icon(Icons.calendar_month), label: const Text('Kalender')),
          ]),
        ),
        SizedBox(
          height: 70,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad}),
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: days.map((d) {
              final sel = DateFormat('yyyy-MM-dd').format(d) == _tglStr;
              return GestureDetector(
                onTap: () { _tgl = d; _load(); },
                child: Container(
                  width: 52, margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(color: sel ? AppTheme.red : Colors.white, borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(DateFormat('E').format(d), style: TextStyle(fontSize: 11, color: sel ? Colors.white : Colors.grey)),
                    Text('${d.day}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black)),
                  ]),
                ),
              );
            }).toList()),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Align(alignment: Alignment.centerLeft,
              child: Text('Geser saklar untuk menutup jam (mis. istirahat/libur). Jam yang sudah dibooking tidak bisa diubah.',
                  style: TextStyle(fontSize: 12, color: Colors.grey))),
        ),
        if (_busy) const LinearProgressIndicator(),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _studio == null
                  ? const Center(child: Text('Belum ada studio. Tambahkan dulu di menu Studio.'))
                  : ListView(padding: const EdgeInsets.all(12), children: AppConstants.jamSesi.map((j) {
                      final booked = _booked[j];
                      final closed = _closed.contains(j);
                      return Card(
                        child: ListTile(
                          leading: Text(j, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          title: booked != null
                              ? Text('Dibooking • $booked')
                              : Text(closed ? 'Ditutup admin' : 'Tersedia'),
                          trailing: booked != null
                              ? const StatusChip('Dibooking', color: Colors.blue)
                              : Switch(
                                  value: !closed, // aktif = tersedia
                                  activeColor: Colors.green,
                                  onChanged: _busy ? null : (v) => _toggle(j, !v),
                                ),
                        ),
                      );
                    }).toList()),
        ),
      ])),
    );
  }
}
