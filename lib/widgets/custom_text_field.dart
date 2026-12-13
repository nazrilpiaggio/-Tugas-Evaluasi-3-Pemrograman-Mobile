import 'package:flutter/material.dart';
import '../config/app_theme.dart';

/// Kolom input dengan label di atas (gaya halaman login) dan kotak lembut.
class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool obscure;
  final int maxLines;
  final TextInputType? keyboard;
  final String? hint;
  final String? Function(String?)? validator;
  const CustomTextField({super.key, required this.controller, required this.label, this.obscure = false,
      this.maxLines = 1, this.keyboard, this.hint, this.validator});

  OutlineInputBorder _b(Color c) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c));

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            obscureText: obscure,
            maxLines: obscure ? 1 : maxLines,
            keyboardType: keyboard,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: AppTheme.muted),
              filled: true,
              fillColor: AppTheme.bg,
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              border: _b(AppTheme.border),
              enabledBorder: _b(AppTheme.border),
              focusedBorder: _b(AppTheme.red),
              errorBorder: _b(AppTheme.red),
              focusedErrorBorder: _b(AppTheme.red),
            ),
            validator: validator ?? (v) => (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null,
          ),
        ]),
      );
}
