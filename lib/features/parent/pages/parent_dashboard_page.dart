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
          IconButton(
            tooltip: 'Rewards',
            icon: const Icon(Icons.card_giftcard),
            onPressed: () => Navigator.pushNamed(context, '/parent_rewards'),
          ),


        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddChildDialog(context, parentUid),
        child: const Icon(Icons.person_add),
      ),

      // ✅ هنا التعديل: بدل ListTile عادية -> Container بالأعلى + Grid بطاقات أطفال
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

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ✅ Container style مثل الصورة
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F0EA), // لون قريب للصورة
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Family Members',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),

                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: docs.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, // 2 مثل الصورة
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 2.4, // بطاقة عريضة مثل الصورة
                        ),
                        itemBuilder: (context, index) {
                          final d = docs[index];
                          final data = d.data();
                          final name = (data['name'] ?? 'طفل').toString();
                          final points = (data['points'] ?? 0);

                          final firstLetter = name.isNotEmpty
                              ? name.characters.first.toUpperCase()
                              : '?';

                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              // ✅ نفس منطقك الأصلي تماماً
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
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.85),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: const Color(0xFFE1E6D8),
                                    child: Text(
                                      firstLetter,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '$points points',
                                          style: TextStyle(
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // ✅ إذا بدك لاحقاً أقسام مهام تحت (Pending/All Tasks) بنضيفها هنا
                const SizedBox(height: 24),
              ],
            ),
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

                await FirebaseFirestore.instance
                    .collection('families')
                    .doc(parentUid)
                    .collection('children')
                    .add({
                  'name': name,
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
