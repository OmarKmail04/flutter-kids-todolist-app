import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChildDashboardPage extends StatelessWidget {
  const ChildDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final childUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Child Dashboard (TEMP)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.of(context).pushNamedAndRemoveUntil(
                '/',
                    (route) => false,
              );
            },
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
                childUid == null ? 'No user logged in' : 'UID: $childUid',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // TEMP buttons (for testing UI navigation later)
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
                onPressed: () async {
                  // same as logout (just a second option)
                  await FirebaseAuth.instance.signOut();
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    '/',
                        (route) => false,
                  );
                },
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
