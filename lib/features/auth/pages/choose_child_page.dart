import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:finalproject/providers/session_provider.dart';

class ChooseChildPage extends StatelessWidget {
  const ChooseChildPage({super.key});

  Future<void> _logoutAndReset(BuildContext context) async {
    await context.read<SessionProvider>().clearAll();
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      });
      return const Scaffold(body: SizedBox.shrink());
    }


    final childrenRef = FirebaseFirestore.instance
        .collection('families')
        .doc(uid)
        .collection('children')
        .orderBy('name');

    return Scaffold(
      appBar: AppBar(
        title: const Text("Who is playing?"),
        actions: [
          IconButton(
            tooltip: 'Logout / Switch Role',
            icon: const Icon(Icons.logout),
            onPressed: () => _logoutAndReset(context),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: childrenRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text("No children yet. Add children from Parent side."),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.2,
            ),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final d = docs[i];
              final data = d.data() as Map<String, dynamic>;
              final name = (data['name'] ?? 'Child').toString();

              return InkWell(
                onTap: () async {
                  await context.read<SessionProvider>().setLastChildId(d.id);
                  if (!context.mounted) return;
                  Navigator.pushReplacementNamed(context, '/child_pin');
                },
                child: Card(
                  child: Center(
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
