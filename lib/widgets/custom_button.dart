import 'package:flutter/material.dart';
import '../config/app_theme.dart';

class CustomButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading, outlined;
  final IconData? icon;
  const CustomButton({super.key, required this.label, this.onPressed, this.loading = false, this.outlined = false, this.icon});

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
    if (outlined) {
      return SizedBox(
        width: double.infinity,
        height: 52,
        child: OutlinedButton(
          onPressed: loading ? null : onPressed,
          style: OutlinedButton.styleFrom(
              shape: shape, foregroundColor: AppTheme.red,
              backgroundColor: AppTheme.pink, side: const BorderSide(color: AppTheme.pinkBorder)),
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ),
      );
    }
    final enabled = onPressed != null && !loading;
    final nonaktif = onPressed == null && !loading; // abu-abu saat belum bisa ditekan
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        color: nonaktif ? const Color(0xFFE6DCDE) : null,
        gradient: nonaktif ? null : AppTheme.gradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: nonaktif
            ? null
            : [BoxShadow(color: AppTheme.red.withOpacity(.30), blurRadius: 22, offset: const Offset(0, 8))],
      ),
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent, foregroundColor: Colors.white, shape: shape),
        child: loading
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 18, color: Colors.white), const SizedBox(width: 8)],
                Text(label,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: nonaktif ? const Color(0xFFA89DA0) : Colors.white)),
              ]),
      ),
    );
  }
}
