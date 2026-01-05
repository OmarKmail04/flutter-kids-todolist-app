import 'package:finalproject/features/parent/pages/parent_dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../features/auth/pages/login_register_page.dart';
import '../../features/child/pages/child_home_page.dart';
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

        // ⬇️ هذا بدل return const HomePage();
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get(),
          builder: (context, userSnap) {
            if (userSnap.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }

            if (!userSnap.hasData) {
              return const LoadingView();
            }

            final userData = userSnap.data!.data() as Map<String, dynamic>;
            final role = userData['role'] ?? 'child';

            // ⬇️ التوجيه حسب الدور
            if (role == 'parent') {
              return const ParentDashboardPage();
            } else {
              return const ChildHomePage();
            }
          },
        );
      },
    );
  }
}