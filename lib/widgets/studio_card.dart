import 'package:flutter/material.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../models/studio_model.dart';

Widget netImg(String? url, {BoxFit fit = BoxFit.cover}) => (url == null || url.isEmpty)
    ? Container(color: Colors.grey.shade300, child: const Icon(Icons.photo_camera, color: Colors.grey))
    : Image.network(url, fit: fit,
        errorBuilder: (_, __, ___) => Container(color: Colors.grey.shade300, child: const Icon(Icons.broken_image)));

class StudioCard extends StatelessWidget {
  final StudioModel studio;
  final VoidCallback onTap;
  const StudioCard({super.key, required this.studio, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final minHarga = studio.packages.isEmpty
        ? null
        : studio.packages.map((p) => p.harga).reduce((a, b) => a < b ? a : b);
    final kapasitas = studio.kapasitas;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Stack(fit: StackFit.expand, children: [
                netImg(studio.foto),
                if (kapasitas != null)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                      child: Text(kapasitas,
                          style: const TextStyle(color: AppTheme.red, fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(studio.nama, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                if ((studio.tagline ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(studio.tagline!, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                  ),
                if (minHarga != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('Mulai ${rp(minHarga)}/org',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.red, fontSize: 13, fontWeight: FontWeight.w800)),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String text;
  final Color color;
  const StatusChip(this.text, {super.key, this.color = AppTheme.red});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
      );
}
