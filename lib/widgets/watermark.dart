import 'package:flutter/material.dart';

/// Cap "VISUAL SPACE STUDIO" miring di atas foto sebelum lunas.
/// [fit] true = teks mengecil mengikuti lebar kotak; false = ukuran tetap dan terpotong di tepi.
class PhotoWatermark extends StatelessWidget {
  final double fontSize;
  final bool fit;
  const PhotoWatermark({super.key, this.fontSize = 9, this.fit = true});

  @override
  Widget build(BuildContext context) {
    final label = Container(
      padding: EdgeInsets.symmetric(horizontal: fontSize * .9, vertical: fontSize * .55),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(.12),
        borderRadius: BorderRadius.circular(fontSize * 1.1),
        border: Border.all(color: Colors.white.withOpacity(.85), width: 1.2),
      ),
      child: Text('VISUAL SPACE STUDIO',
          softWrap: false,
          style: TextStyle(
              color: Colors.white.withOpacity(.92), fontSize: fontSize, fontWeight: FontWeight.w900, letterSpacing: fontSize * .12)),
    );
    final rotated = Transform.rotate(angle: -.2, child: label);
    return IgnorePointer(
      child: ClipRect(
        child: Center(
          child: fit
              ? Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FittedBox(fit: BoxFit.scaleDown, child: rotated))
              : OverflowBox(maxWidth: double.infinity, child: rotated),
        ),
      ),
    );
  }
}
