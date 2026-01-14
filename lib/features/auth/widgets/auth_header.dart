import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/colors.dart';
import '../../../core/constants/sizes.dart';

class AuthHeader extends StatefulWidget {
  const AuthHeader({super.key});

  @override
  State<AuthHeader> createState() => AuthHeaderState();
}

class AuthHeaderState extends State<AuthHeader> with TickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  late final AnimationController _tapCtrl;

  @override
  void initState() {
    super.initState();

    // حركة تنفّس/طفو خفيفة جداً
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    // حركة “تفاعل” سريعة عند الضغط على طفل
    _tapCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _tapCtrl.dispose();
    super.dispose();
  }

  /// نادّيها لما تختاري طفل عشان التيغر يعمل حركة لطيفة
  Future<void> playTap() async {
    if (!mounted) return;
    if (_tapCtrl.isAnimating) return;

    await _tapCtrl.forward(from: 0);
    await _tapCtrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        // ✅ was AppColors.yellow -> now uses new colors file
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(AppSizes.headerRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ===== Decorative dots (خفيفة وما تتعارض) =====
          Positioned(
            left: 18,
            top: 22,
            child: _Dot(size: 10, color: Colors.white.withOpacity(0.55)),
          ),
          Positioned(
            right: 86,
            top: 30,
            child: _Dot(size: 14, color: AppColors.pinkDot.withOpacity(0.70)),
          ),
          Positioned(
            right: 48,
            top: 82,
            child: _Dot(size: 10, color: AppColors.purpleDot.withOpacity(0.70)),
          ),

          // ===== Text =====
          Positioned(
            left: 16,
            top: 18,
            right: 150,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Future Kids",
                  style: GoogleFonts.nunito(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Fun tasks, rewards,\nand learning ✨",
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withOpacity(0.92),
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),

          // ===== Lottie as illustration (نفس مكانك + تفاعل لطيف) =====
          Positioned(
            right: -10,
            bottom: -6,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: Listenable.merge([_floatCtrl, _tapCtrl]),
                builder: (context, child) {
                  // float خفيف: up/down 0..1
                  final floatT = Curves.easeInOut.transform(_floatCtrl.value);
                  final floatDy = (1 - floatT) * 6.0; // 6px حركة خفيفة

                  // tap تفاعل: pop صغير
                  final tapT = Curves.easeOut.transform(_tapCtrl.value);
                  final tapScale = 1.0 + (0.06 * tapT); // تكبير لطيف 6%
                  final tapDy = -6.0 * tapT; // يطلع شوي لفوق

                  return Transform.translate(
                    offset: Offset(0, floatDy + tapDy),
                    child: Transform.scale(
                      scale: tapScale,
                      child: child,
                    ),
                  );
                },
                child: Opacity(
                  opacity: 0.95,
                  child: SizedBox(
                    width: 150,
                    height: 150,
                    child: Lottie.asset(
                      "assets/animations/CuteTiger.json",
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.pets_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final double size;
  final Color color;
  const _Dot({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
