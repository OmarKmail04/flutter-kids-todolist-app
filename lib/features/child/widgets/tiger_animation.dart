import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class TigerAnimation extends StatelessWidget {
  final int completedTasks;

  const TigerAnimation({super.key, required this.completedTasks});

  String _asset() {
    if (completedTasks == 0) return 'assets/animations/tiger_sad.json';
    if (completedTasks < 3) return 'assets/animations/tiger_happy.json';
    return 'assets/animations/tiger_excited.json';
  }

  @override
  Widget build(BuildContext context) {
    return Lottie.asset(_asset(), height: 220);
  }
}
