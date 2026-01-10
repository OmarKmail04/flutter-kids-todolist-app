import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/colors.dart';

class AppTheme {
  static ThemeData light() {
    final base = ThemeData.light();

    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: GoogleFonts.nunitoTextTheme(base.textTheme).copyWith(
        // العناوين
        titleLarge: GoogleFonts.nunito(
          fontSize: 22, // كان أصغر → كبرناه
          fontWeight: FontWeight.w900,
          color: AppColors.textDark,
        ),
        titleMedium: GoogleFonts.nunito(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: AppColors.textDark,
        ),

        // نصوص عادية
        bodyLarge: GoogleFonts.nunito(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: AppColors.textDark,
        ),
        bodyMedium: GoogleFonts.nunito(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: AppColors.textDark,
        ),
        bodySmall: GoogleFonts.nunito(
          fontSize: 13, // كان 11–12 → هلا أوضح
          fontWeight: FontWeight.w700,
          color: AppColors.textSoft,
        ),
      ),
    );
  }
}
