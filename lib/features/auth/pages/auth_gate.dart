import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'login_register_page.dart';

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

        // 🚨 NOT LOGGED IN → ALWAYS LOGIN PAGE
        if (user == null) {
          return const LoginRegisterPage();
        }

        // ✅ LOGGED IN → GO TO REAL APP (NOT TEXT)
        return const HomePlaceholder();
      },
    );
  }
}


// this code is TEMPORARRYYY موقتتتت عبيل ما نعمل االداش
// testing for logging in for now uuntil we finis the dashboards part

class HomePlaceholder extends StatelessWidget {
  const HomePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          )
        ],
      ),
      body: const Center(
        child: Text(
          'You are logged in 🎉',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
