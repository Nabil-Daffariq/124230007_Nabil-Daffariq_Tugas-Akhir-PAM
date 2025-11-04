import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  static TextStyle headline1 = GoogleFonts.poppins(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: AppColors.black,
  );

  static TextStyle headline2 = GoogleFonts.poppins(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: AppColors.black,
  );

  static TextStyle subHeader = GoogleFonts.poppins(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    color: AppColors.black,
  );

  static TextStyle bodyText1 = GoogleFonts.poppins(
    fontSize: 16,
    color: AppColors.greyText,
  );

  static TextStyle bodyText2 = GoogleFonts.poppins(
    fontSize: 14,
    color: AppColors.greyText,
  );

  static TextStyle hintText = GoogleFonts.poppins(
    fontSize: 14,
    color: AppColors.lightGreyText,
  );

  static TextStyle buttonText = GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.white,
  );

  static TextStyle linkText = GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.primaryBlue,
  );

  static String? get fontName => null;
  static TextStyle? get subtitle1 => null;
  static TextStyle? get button => null;
}
