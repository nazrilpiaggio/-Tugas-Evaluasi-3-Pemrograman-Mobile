import 'package:flutter/material.dart';
import '../config/app_theme.dart';

/// AppBar putih dengan tombol kembali pink (gaya halaman Profil).
PreferredSizeWidget vsAppBar(BuildContext context, String title, {Widget? trailing, bool showBack = true}) => AppBar(
      title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      shape: const Border(bottom: BorderSide(color: AppTheme.border)),
      automaticallyImplyLeading: false,
      leadingWidth: 64,
      leading: !showBack
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
              child: Material(
                color: AppTheme.pink,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppTheme.pinkBorder)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.maybePop(context),
                  child: const Icon(Icons.chevron_left_rounded, color: AppTheme.red, size: 28),
                ),
              ),
            ),
      actions: trailing == null ? null : [Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: trailing))],
    );
