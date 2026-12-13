import 'package:flutter/material.dart';

/// Helper layout responsif untuk HP kecil/besar, tablet, dan desktop.
class ResponsiveHelper {
  ResponsiveHelper._();

  static const double formMaxWidth = 720;
  static const double contentMaxWidth = 1000;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 600;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 900;

  /// Menghitung kolom berdasarkan lebar aktual, bukan hanya tipe perangkat.
  static int columns(
    double width, {
    double minItemWidth = 160,
    double spacing = 12,
    int minColumns = 1,
    int maxColumns = 5,
    bool evenOnly = false,
  }) {
    if (!width.isFinite || width <= 0) return minColumns;
    var count = ((width + spacing) / (minItemWidth + spacing)).floor();
    if (evenOnly && count > 2 && count.isOdd) count--;
    return count.clamp(minColumns, maxColumns).toInt();
  }

  static int gridCount(BuildContext context, {int phone = 2}) {
    final width = MediaQuery.sizeOf(context).width;
    return columns(
      width,
      minItemWidth: width < 600 ? 145 : 190,
      spacing: 12,
      minColumns: phone,
      maxColumns: width >= 1100 ? 5 : 4,
    );
  }

  static double heroHeight(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return (width * 0.72).clamp(220.0, 420.0).toDouble();
  }

  /// Memusatkan halaman/form agar tidak terlalu melebar di tablet/desktop.
  static Widget center(
    Widget child, {
    double maxWidth = formMaxWidth,
  }) =>
      Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );
}
