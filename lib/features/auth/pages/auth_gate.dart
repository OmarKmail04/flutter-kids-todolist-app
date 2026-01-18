import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import 'login_register_page.dart';
import '../../../providers/session_provider.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  void _navOnce(BuildContext context, String route) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      Navigator.pushReplacementNamed(context, route);
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();

    if (!session.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) return const LoginRegisterPage();

        // ✅ child flow
        if (session.lastRole == 'child') {
          if (session.lastChildId != null) {
            _navOnce(context, '/child_pin');
          } else {
            _navOnce(context, '/choose_child');
          }
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // ✅ parent (default)
        _navOnce(context, '/parent');
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      },
    );



  }
}
