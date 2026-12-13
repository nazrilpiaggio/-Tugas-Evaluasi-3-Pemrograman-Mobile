import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import 'custom_button.dart';

/// Bottom sheet untuk mengisi / mengubah catatan. Return null bila dibatalkan.
Future<String?> showCatatanSheet(BuildContext context,
        {required String title, required String hint, String initial = ''}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _CatatanSheet(title: title, hint: hint, initial: initial),
    );

/// Dialog konfirmasi hapus. Return true bila pengguna menekan "Hapus".
Future<bool> konfirmasiHapus(BuildContext context, {required String judul, required String isi}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(judul, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      content: Text(isi),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Hapus', style: TextStyle(color: AppTheme.red, fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
  return ok ?? false;
}

class _CatatanSheet extends StatefulWidget {
  final String title, hint, initial;
  const _CatatanSheet({required this.title, required this.hint, required this.initial});
  @override
  State<_CatatanSheet> createState() => _CatatanSheetState();
}

class _CatatanSheetState extends State<_CatatanSheet> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          TextField(
            controller: _c,
            autofocus: true,
            maxLines: 4,
            maxLength: 300,
            decoration: InputDecoration(hintText: widget.hint),
          ),
          const SizedBox(height: 8),
          CustomButton(label: 'Simpan', onPressed: () => Navigator.pop(context, _c.text.trim())),
        ]),
      );
}
