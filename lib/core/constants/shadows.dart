import 'package:flutter/material.dart';

class AppShadows {
  AppShadows._();

  static List<BoxShadow> header = [
    BoxShadow(
      color: Colors.black.withOpacity(0.10),
      blurRadius: 28,
      offset: const Offset(0, 14),
    ),
  ];

  static List<BoxShadow> sheet = [
    BoxShadow(
      color: Colors.black.withOpacity(0.10),
      blurRadius: 36,
      offset: const Offset(0, 10),
    ),
  ];

  static List<BoxShadow> softField = [
    BoxShadow(
      color: Colors.black.withOpacity(0.03),
      blurRadius: 14,
      offset: const Offset(0, 8),
    ),
  ];

  // ✅ NEW: card shadow (للـ child_select_card وغيره)
  static List<BoxShadow> card = [
    BoxShadow(
      color: Colors.black.withOpacity(0.06),
      blurRadius: 18,
      offset: const Offset(0, 10),
    ),
  ];
}
