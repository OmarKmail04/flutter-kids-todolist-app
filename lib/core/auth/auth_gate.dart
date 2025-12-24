import 'package:finalproject/features/home/pages/home_pag.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../features/auth/pages/login_register_page.dart';
import '../../features/verify_email/pages/verify_email_page.dart';
import '../../widgets/loading_view.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }

        final user = snap.data;
        if (user == null) return const LoginRegisterPage();
        if (!user.emailVerified) return const VerifyEmailPage();

        return const HomePage();
      },
    );
  }
}
