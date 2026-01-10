import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/colors.dart';
import '../../../core/constants/sizes.dart';

class RoleChips extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const RoleChips({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget chip(String v, String label, IconData icon) {
      final active = value == v;
      return Expanded(
        child: InkWell(
          onTap: () => onChanged(v),
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: active ? AppColors.yellow : Colors.white,
              borderRadius: BorderRadius.circular(AppSizes.cardRadius),
              border: Border.all(
                color: active ? AppColors.yellow : AppColors.fieldBorder,
              ),
              boxShadow: active
                  ? [
                BoxShadow(
                  color: AppColors.yellow.withOpacity(0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 10),
                )
              ]
                  : [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: active ? Colors.white : AppColors.textDark),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w900,
                    color: active ? Colors.white : AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        chip("parent", "Parent", Icons.supervisor_account_outlined),
        const SizedBox(width: 10),
        chip("child", "Child", Icons.child_care_outlined),
      ],
    );
  }
}
