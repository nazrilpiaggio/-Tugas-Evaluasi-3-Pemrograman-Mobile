import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/booking_model.dart';

// Widget kecil yang dipakai di halaman admin (dashboard & kelola booking)

/// Kode booking, contoh: VS-3F9A2B
String kodeBooking(BookingModel b) => 'VS-${b.id.substring(0, 6).toUpperCase()}';

class KodeBadge extends StatelessWidget {
  final String kode;
  final bool putih; // true kalau dipasang di atas kartu pink
  const KodeBadge(this.kode, {super.key, this.putih = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: putih ? Colors.white : AppTheme.pink,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.pinkBorder),
      ),
      child: Text(kode,
          style: const TextStyle(
              fontFamily: 'monospace', fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.red)),
    );
  }
}

/// Chip status booking versi admin (warnanya sesuai desain Figma)
class StatusBookingChip extends StatelessWidget {
  final BookingModel booking;
  final bool adaFoto;
  const StatusBookingChip(this.booking, {super.key, this.adaFoto = false});

  @override
  Widget build(BuildContext context) {
    String label;
    Color bg, fg;

    if (booking.status == 'cancelled') {
      label = 'Dibatalkan';
      bg = const Color(0xFFEEEAEA);
      fg = const Color(0xFF7A7174);
    } else if (booking.status == 'completed') {
      if (adaFoto) {
        label = 'Foto Tersedia';
        bg = AppTheme.pink;
        fg = AppTheme.red;
      } else {
        label = 'Selesai';
        bg = const Color(0xFFD1FAE5);
        fg = const Color(0xFF047857);
      }
    } else if (booking.status == 'confirmed') {
      label = 'DP Terverifikasi';
      bg = const Color(0xFFDCE8FF);
      fg = const Color(0xFF2456C7);
    } else {
      label = 'Menunggu DP';
      bg = const Color(0xFFFFF0BF);
      fg = const Color(0xFF9A5B00);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800)),
    );
  }
}
