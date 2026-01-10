import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/colors.dart';
import '../../../core/constants/sizes.dart';

class AuthSheet extends StatelessWidget {
  final TabController tabController;
  final Widget child;

  const AuthSheet({
    super.key,
    required this.tabController,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.sheet.withOpacity(0.96),
        borderRadius: BorderRadius.circular(AppSizes.sheetRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 36,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(color: Colors.white.withOpacity(0.85)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        child: Column(
          children: [
            // handle
            Container(
              width: AppSizes.handleW,
              height: AppSizes.handleH,
              decoration: BoxDecoration(
                color: AppColors.handle,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 12),

            // Tabs (نفس شكل كودك)
            Container(
              height: AppSizes.tabH,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppSizes.tabRadius),
                border: Border.all(color: AppColors.border),
              ),
              child: TabBar(
                controller: tabController,
                labelColor: Colors.white,
                unselectedLabelColor: AppColors.textDark,
                indicator: BoxDecoration(
                  color: AppColors.coral,
                  borderRadius: BorderRadius.circular(AppSizes.tabIndicatorRadius),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.coral.withOpacity(0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelStyle: GoogleFonts.nunito(fontWeight: FontWeight.w900),
                tabs: const [
                  Tab(text: "Login"),
                  Tab(text: "Register"),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
