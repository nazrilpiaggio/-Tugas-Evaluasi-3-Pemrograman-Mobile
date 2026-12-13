import 'package:flutter/material.dart';
import '../config/app_theme.dart';

/// Bottom bar pelanggan: Beranda, Booking, Foto Saya.
/// [selected] boleh null (mis. di halaman Profil, tidak ada tab yang aktif).
class PelangganNavBar extends StatelessWidget {
  final int? selected;
  final ValueChanged<int> onTap;
  const PelangganNavBar({super.key, required this.selected, required this.onTap});

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.calendar_today_outlined, Icons.calendar_today_rounded, 'Booking'),
    (Icons.image_outlined, Icons.image_rounded, 'Foto Saya'),
  ];

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppTheme.border))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(child: _item(i, selected == i)),
            ]),
          ),
        ),
      );

  Widget _item(int i, bool on) {
    final (icon, activeIcon, label) = _items[i];
    final color = on ? AppTheme.red : AppTheme.muted;
    return InkWell(
      onTap: () => onTap(i),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(color: on ? AppTheme.pink : Colors.transparent, borderRadius: BorderRadius.circular(16)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(on ? activeIcon : icon, color: color, size: 24),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)),
        ]),
      ),
    );
  }
}
