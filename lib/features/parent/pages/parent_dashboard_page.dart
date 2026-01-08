import 'package:finalproject/features/parent/pages/parent_child_tasks_page.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../../../providers/session_provider.dart';
import 'parent_child_achievements_page.dart';

class ParentDashboardPage extends StatelessWidget {
  const ParentDashboardPage({super.key});

  Future<void> _logoutAndReset(BuildContext context) async {
    await context.read<SessionProvider>().clearAll();
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final parentUid = FirebaseAuth.instance.currentUser!.uid;

    final childrenRef = FirebaseFirestore.instance
        .collection('families')
        .doc(parentUid)
        .collection('children')
        .orderBy('name');

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم ولي الأمر'),
        actions: [
          IconButton(
            tooltip: 'Logout / Switch Role',
            icon: const Icon(Icons.logout),
            onPressed: () => _logoutAndReset(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddChildDialog(context, parentUid),
        child: const Icon(Icons.person_add),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: childrenRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('لا يوجد أطفال مضافين بعد'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final d = docs[index];
              final data = d.data();
              final name = (data['name'] ?? 'طفل').toString();
              final points = (data['points'] ?? 0);

              return ListTile(
                leading: const Icon(Icons.child_care),
                title: Text(name),
                subtitle: Text('النقاط: $points'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ParentChildTasksPage(
                        familyId: parentUid,
                        childId: d.id,
                        childName: name,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _showAddChildDialog(BuildContext context, String parentUid) {
    final nameController = TextEditingController();
    final pinController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('إضافة طفل'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'اسم الطفل',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'PIN للطفل',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              child: const Text('إلغاء'),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              child: const Text('إضافة'),
              onPressed: () async {
                final name = nameController.text.trim();
                final pin = pinController.text.trim();

                if (name.isEmpty || pin.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('ادخل الاسم و PIN')),
                  );
                  return;
                }

                // ✅ add child under families/{uid}/children
                await FirebaseFirestore.instance
                    .collection('families')
                    .doc(parentUid)
                    .collection('children')
                    .add({
                  'name': name,
                  // مبدئياً نخزن pin مباشرة (وبعدين بنعمل hash)
                  'pin': pin,
                  'points': 0,
                  'createdAt': FieldValue.serverTimestamp(),
                });

                Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }
}
