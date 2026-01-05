import 'package:flutter/material.dart';

class ChildDashboardPage extends StatelessWidget {
  final String childId;

  const ChildDashboardPage({super.key, required this.childId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('صفحة الطفل'),
      ),
      body: Center(
        child: Text(
          'Dashboard للطفل\nID: $childId',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
