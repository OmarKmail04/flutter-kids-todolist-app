import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand
  static const Color yellow = Color(0xFFF7B500);
  static const Color coral = Color(0xFFEF6A57);

  // Background gradient
  static const Color bgTop = Color(0xFFFFF3E3);
  static const Color bgBottom = Color(0xFFFFE3C2);

  static const LinearGradient appGradient = LinearGradient(
    colors: [bgTop, bgBottom],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Text
  static const Color textDark = Color(0xFF222222);
  static const Color textSoft = Color(0xFF9AA0A6);

  // Surfaces
  static const Color sheet = Color(0xFFFFFBF3);
  static const Color surface = Colors.white;

  // Borders / lines
  static const Color border = Color(0xFFEFEFEF);
  static const Color fieldBorder = Color(0xFFE9E9E9);
  static const Color handle = Color(0xFFE5E5E5);

  // Status
  static const Color errorBg = Color(0xFFFFE6E6);
  static const Color errorText = Color(0xFFB00020);

  // Decorative dots (مثل كودك)
  static const Color pinkDot = Color(0xFFFF5A76);
  static const Color purpleDot = Color(0xFF6D4CFF);
}
