import 'package:flutter/material.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/sizes.dart';
import '../../../core/constants/shadows.dart';

class AppSheet extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final bool showHandle;

  const AppSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 16),
    this.showHandle = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.sheet.withOpacity(0.96),
        borderRadius: BorderRadius.circular(AppSizes.sheetRadius),
        border: Border.all(color: Colors.white.withOpacity(0.85)),
        boxShadow: AppShadows.sheet,
      ),
      child: Padding(
        padding: padding,
        child: Column(
          children: [
            if (showHandle) ...[
              Container(
                width: AppSizes.handleW,
                height: AppSizes.handleH,
                decoration: BoxDecoration(
                  color: AppColors.handle,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
