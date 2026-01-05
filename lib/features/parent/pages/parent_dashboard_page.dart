import 'package:finalproject/features/child/pages/child_dashboard_page.dart';
import 'package:finalproject/features/parent/pages/parent_child_achievements_page.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ParentDashboardPage extends StatelessWidget {
  const ParentDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final parentUid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم ولي الأمر'),
        actions: [IconButton(
          icon: const Icon(Icons.logout),
          onPressed: () async {
            await FirebaseAuth.instance.signOut();
            Navigator.of(context).pushNamedAndRemoveUntil(
              '/',  // Route name المحدد في main.dart
                  (route) => false,
            );
          },
        ),],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showAddChildDialog(context, parentUid);
        },
        child: const Icon(Icons.person_add),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(parentUid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final List children = data['children'] ?? [];

          if (children.isEmpty) {
            return const Center(
              child: Text('لا يوجد أطفال مضافين بعد'),
            );
          }

          return ListView.builder(
            itemCount: children.length,
            itemBuilder: (context, index) {
              final childId = children[index];

              return StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(childId)
                    .snapshots(),
                builder: (context, childSnap) {
                  if (!childSnap.hasData) {
                    return const SizedBox();
                  }

                  final child =
                  childSnap.data!.data() as Map<String, dynamic>;
                  return ListTile(
                    leading: const Icon(Icons.child_care),
                    title: Text(child['name'] ?? 'طفل'),
                    subtitle: Text('النقاط: ${child['points'] ?? 0}'),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChildAchievementsPage(
                            childId: childId,
                            childName: child['name'] ?? 'طفل',
                          ),
                        ),
                      );
                    },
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
    final emailController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('إضافة طفل عبر Email'),
          content: TextField(
            controller: emailController,
            decoration: const InputDecoration(
              hintText: 'child@email.com',
            ),
          ),
          actions: [
            TextButton(
              child: const Text('إلغاء'),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              child: const Text('إضافة'),
              onPressed: () async {
                final email = emailController.text.trim();

                final query = await FirebaseFirestore.instance
                    .collection('users')
                    .where('email', isEqualTo: email)
                    .where('role', isEqualTo: 'Son')
                    .get();

                if (query.docs.isEmpty) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('الطفل غير موجود')),
                  );
                  return;
                }

                final childDoc = query.docs.first;
                final childId = childDoc.id;

                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(parentUid)
                    .update({
                  'children': FieldValue.arrayUnion([childId])
                });

                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(childId)
                    .update({
                  'parentId': parentUid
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
