import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../../../providers/session_provider.dart';

class ChildDashboardPage extends StatelessWidget {
  const ChildDashboardPage({super.key});

  Future<void> _logoutAndReset(BuildContext context) async {
    await context.read<SessionProvider>().clearAll();
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Child Dashboard (TEMP)'),
        actions: [
          IconButton(
            tooltip: 'Logout / Switch Role',
            icon: const Icon(Icons.logout),
            onPressed: () => _logoutAndReset(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.child_care, size: 64),
              const SizedBox(height: 12),
              const Text(
                'Temporary Child Dashboard',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                uid == null ? 'No user logged in' : 'Family UID: $uid',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // TEMP button (for testing UI navigation later)
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('TEMP button clicked')),
                  );
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Test Button'),
              ),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: () => _logoutAndReset(context),
                icon: const Icon(Icons.logout),
                label: const Text('Logout / Switch Role'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
