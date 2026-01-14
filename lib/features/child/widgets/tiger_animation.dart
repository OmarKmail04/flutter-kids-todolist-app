import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class TigerAnimation extends StatelessWidget {
  /// XP progress from 0.0 to 1.0
  final double xpRatio;

  /// Optional size
  final double height;

  const TigerAnimation({
    super.key,
    required this.xpRatio,
    this.height = 92,
  });

  String _asset() {
    // Mood rules:
    // 0%      => sleepy/sad
    // 1–60%   => happy
    // 60%+    => excited
    if (xpRatio <= 0.0) return 'assets/animations/tiger_sad.json';
    if (xpRatio < 0.60) return 'assets/animations/tiger_happy.json';
    return 'assets/animations/tiger_excited.json';
  }

  String bubbleText() {
    if (xpRatio <= 0.0) return "No XP yet… let's start! 😴";
    if (xpRatio < 0.60) return "Nice! Keep going 🙂";
    return "WOW! You're on fire! 🤩";
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: height,
      height: height,
      child: Lottie.asset(
        _asset(),
        repeat: true,
        fit: BoxFit.contain,
      ),
    );
  }
}
