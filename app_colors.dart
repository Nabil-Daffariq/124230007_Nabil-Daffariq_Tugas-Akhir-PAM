import 'package:flutter/material.dart';

class AppColors {
  static const Color primaryBlue = Color(0xFF4285F4);
  static const Color darkBlue = Color(0xFF1A73E8);
  static const Color lightBlue = Color(0xFFE8F0FE);

  static const Color white = Colors.white;
  static const Color black = Colors.black;
  static const Color greyText =
      Color(0xFF5F6368); // Abu-abu gelap untuk teks body
  static const Color lightGreyText =
      Color(0xFF9AA0A6); // Abu-abu muda untuk hint text
  static const Color borderGrey =
      Color(0xFFDADCE0); // Abu-abu untuk border input
  // Warna Background
  static const Color backgroundLight =
      Color(0xFFF1F3F4); // Background utama aplikasi
  static const Color cardBackground = Colors.white; // Background untuk card
  static const Color errorRed = Color(0xFFEA4335); // Merah untuk pesan error
  static const Color successGreen = Color(0xFF34A853); // Hijau untuk sukses
  static const Color bottomNavActive = primaryBlue;
  static const Color bottomNavInactive = greyText;
  static const Color medRemindGreen = Color(0xFF20A090);
  static Color? textGrey;
  static Color? get primary => null;
  static Color? get background => null;
  static Color? get surface => null;
  static Color? get textLight => null;
  static Color? get textSecondary => null;
}
