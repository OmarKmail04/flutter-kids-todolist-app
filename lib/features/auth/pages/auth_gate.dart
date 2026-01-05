import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'login_register_page.dart';
// عدّل الاستيرادات حسب صفحاتك الفعلية لاحقًا:
// import '../../parent/pages/parent_dashboard_page.dart';
// import '../../child/pages/choose_child_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        // Not logged in
        if (user == null) {
          return const LoginRegisterPage();
        }

        // Logged in
        // مؤقتًا: رجّع نفس الصفحة أو اعمل توجيه حسب role لاحقًا
        return const Scaffold(
          body: Center(child: Text('Logged in ✅')),
        );
      },
    );
  }
}
