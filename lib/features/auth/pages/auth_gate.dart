import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'login_register_page.dart';
import 'package:finalproject/features/parent/pages/parent_dashboard_page.dart'; // ✅ عدّل المسار حسب مشروعك
import 'package:finalproject/features/child/pages/child_dashboard_page.dart';



class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const LoginRegisterPage();
        }

        // ✅ Logged in → go to role selection page
        return const ParentDashboardPage();
      },
    );
  }
}
