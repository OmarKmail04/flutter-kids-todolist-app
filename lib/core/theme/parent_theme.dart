import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/sizes.dart';

class ParentTheme {
  ParentTheme._();

  static ThemeData apply(ThemeData base) {
    final t = base.textTheme;

    final scheme = base.colorScheme.copyWith(
      primary: AppColors.primary,   // ✅ coral CTA
      secondary: AppColors.accent,  // ✅ yellow accent
      surface: AppColors.surface,
      error: AppColors.errorText,
    );

    final radius = BorderRadius.circular(AppSizes.cardRadius);

    return base.copyWith(
      colorScheme: scheme,

      // ✅ نفس البيج اللي بالصورة
      scaffoldBackgroundColor: AppColors.bgTop,

      // ✅ AppBar مثل الصور: شفاف، عنوان يسار، أيقونات يمين
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.textDark,
        titleTextStyle: t.titleLarge?.copyWith(
          fontWeight: FontWeight.w900,
          color: AppColors.textDark,
        ),
      ),

      // ✅ كروت الأب: بيضاء + border خفيف + ظل ناعم جدًا
      cardTheme: base.cardTheme.copyWith(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.fieldBorder, width: 1),
        ),
      ),

      // ✅ Divider خفيف
      dividerTheme: const DividerThemeData(
        thickness: 1,
        space: 1,
        color: AppColors.border,
      ),

      // ✅ FAB (زر إضافة طفل/مهمة) باللون الأصفر مثل بعض لقطاتك
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent, // yellow
        foregroundColor: AppColors.textDark,
        elevation: 2,
      ),

      // ✅ NavigationBar (bottom tabs) أقرب للصور
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        elevation: 0,
        indicatorColor: AppColors.accent.withOpacity(0.25),
        labelTextStyle: MaterialStatePropertyAll(
          t.bodySmall?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),

      // ✅ أزرار الأب: CTA coral، وOutlined أبيض بحدود
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(AppSizes.btnH),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: t.bodyLarge?.copyWith(fontWeight: FontWeight.w900),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textDark,
          backgroundColor: Colors.white,
          minimumSize: const Size.fromHeight(AppSizes.btnH),
          side: const BorderSide(color: AppColors.fieldBorder, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: t.bodyLarge?.copyWith(fontWeight: FontWeight.w900),
        ),
      ),

      // ✅ Chips (الفلاتر: All/Assigned/…) مثل الصور: أبيض وحدود
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white,
        selectedColor: AppColors.primary.withOpacity(0.12), // coral tint
        labelStyle: t.bodySmall?.copyWith(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        side: const BorderSide(color: AppColors.fieldBorder),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    );
  }
}
