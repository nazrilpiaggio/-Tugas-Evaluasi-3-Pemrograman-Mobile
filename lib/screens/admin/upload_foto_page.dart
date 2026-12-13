import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../services/firebase_service.dart';
import '../../services/storage_service.dart';
import '../../utils/responsive_helper.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/vs_app_bar.dart';

class UploadFotoPage extends StatefulWidget {
  final BookingModel booking;
  const UploadFotoPage({super.key, required this.booking});
  @override
  State<UploadFotoPage> createState() => _UploadFotoPageState();
}

class _UploadFotoPageState extends State<UploadFotoPage> {
  final List<XFile> _files = [];
  final List<Uint8List> _bytes = []; // isi foto, disimpan supaya preview tidak dibaca ulang
  int _done = 0;
  bool _uploading = false;
  bool _berhasil = false;
  bool _busy = false;

  void _msg(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _pilih() async {
    final f = await ImagePicker().pickMultiImage(imageQuality: 90);
    for (final x in f) {
      _files.add(x);
      _bytes.add(await x.readAsBytes());
    }
    if (mounted) setState(() {});
  }

  void _hapus(int i) {
    setState(() {
      _files.removeAt(i);
      _bytes.removeAt(i);
    });
  }

  Future<void> _upload() async {
    setState(() => _uploading = true);
    try {
      // kalau sempat gagal di tengah jalan, lanjut dari foto yang belum terunggah
      for (var i = _done; i < _files.length; i++) {
        final path = await StorageService.uploadPhoto(widget.booking.id, _files[i]);
        await DbService.addPhoto(widget.booking.id, path);
        if (mounted) setState(() => _done++);
      }
      if (mounted) setState(() => _berhasil = true);
    } catch (e) {
      _msg('Gagal setelah $_done foto: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _tandaiSelesai() async {
    setState(() => _busy = true);
    try {
      await DbService.setBookingStatus(widget.booking.id, 'completed');
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _msg('Gagal: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- potongan tampilan ----------

  Widget _baris(String label, String nilai) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
          const Spacer(),
          Text(nilai, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        ]),
      );

  Widget _kartuTarget(BookingModel b) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('TARGET BOOKING',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppTheme.muted)),
          const SizedBox(height: 6),
          _baris('Booking', kodeBooking(b)),
          _baris('Customer', b.customerNama),
          _baris('Studio', b.studioNama),
        ]),
      );

  Widget _kotakPilih() => GestureDetector(
        onTap: _uploading ? null : _pilih,
        child: CustomPaint(
          painter: _GarisPutus(),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 36),
            child: const Column(children: [
              Icon(Icons.photo_camera_outlined, size: 34, color: AppTheme.muted),
              SizedBox(height: 12),
              Text('Pilih Foto untuk Diunggah', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              SizedBox(height: 2),
              Text('JPG, PNG · Maks 20MB per file', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            ]),
          ),
        ),
      );

  Widget _grid() => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4, mainAxisSpacing: 8, crossAxisSpacing: 8),
        itemCount: _bytes.length,
        itemBuilder: (_, i) => ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(fit: StackFit.expand, children: [
            Image.memory(_bytes[i], fit: BoxFit.cover),
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: _uploading ? null : () => _hapus(i),
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(color: Colors.black.withOpacity(.55), shape: BoxShape.circle),
                  child: const Icon(Icons.close, size: 12, color: Colors.white),
                ),
              ),
            ),
          ]),
        ),
      );

  Widget _tampilanPilih(BookingModel b) => ListView(padding: const EdgeInsets.all(16), children: [
        _kartuTarget(b),
        const SizedBox(height: 14),
        _kotakPilih(),
        if (_files.isNotEmpty) ...[
          const SizedBox(height: 14),
          _grid(),
          const SizedBox(height: 12),
          Center(child: Text('${_files.length} foto dipilih', style: const TextStyle(fontSize: 12, color: AppTheme.muted))),
        ],
        const SizedBox(height: 16),
      ]);

  Widget _tampilanBerhasil(BookingModel b) => ListView(padding: const EdgeInsets.all(16), children: [
        _kartuTarget(b),
        const SizedBox(height: 56),
        Center(
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFD1FAE5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF9FE7C8)),
            ),
            child: const Icon(Icons.check, color: Color(0xFF047857)),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Unggahan Berhasil!',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text('${_files.length} foto telah diunggah ke cloud. Customer dapat melihat fotonya sekarang.',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppTheme.muted, height: 1.4)),
        ),
      ]);

  // tombol + progress di bawah layar
  Widget _bawah() {
    if (_berhasil) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: CustomButton(label: 'Tandai Sesi Selesai', loading: _busy, onPressed: _tandaiSelesai),
      );
    }
    final persen = _files.isEmpty ? 0.0 : _done / _files.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (_uploading) ...[
          Row(children: [
            const Text('Mengunggah...', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            const Spacer(),
            Text('${(persen * 100).round()}%', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: persen,
              minHeight: 8,
              color: AppTheme.red,
              backgroundColor: const Color(0xFFE6DCDE),
            ),
          ),
          const SizedBox(height: 12),
        ],
        CustomButton(
          label: _uploading ? 'Mengunggah...' : 'Unggah ${_files.length} Foto ke Cloud',
          onPressed: (_files.isEmpty || _uploading) ? null : _upload,
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: vsAppBar(context, 'Unggah Foto'),
      body: ResponsiveHelper.center(Column(children: [
        Expanded(child: _berhasil ? _tampilanBerhasil(b) : _tampilanPilih(b)),
        _bawah(),
      ])),
    );
  }
}

// menggambar kotak dengan garis putus-putus
class _GarisPutus extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = const Color(0xFFD9CFD1)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)));
    for (final m in path.computeMetrics()) {
      double jarak = 0;
      while (jarak < m.length) {
        canvas.drawPath(m.extractPath(jarak, jarak + 6), cat);
        jarak += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
