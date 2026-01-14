import 'package:flutter/material.dart';
import '../../../core/constants/colors.dart';

class AppGradientBg extends StatelessWidget {
  final Widget child;
  const AppGradientBg({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.appGradient, // ✅ بيج/بيج فقط من AppColors
      ),
      child: child,
    );
  }
}
