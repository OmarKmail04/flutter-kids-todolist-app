import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/session_provider.dart';

class ChildCompletedTasksPage extends StatelessWidget {
  const ChildCompletedTasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final familyId = FirebaseAuth.instance.currentUser?.uid;
    final childId = context.watch<SessionProvider>().lastChildId;

    if (familyId == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }
    if (childId == null || childId.isEmpty) {
      return const Scaffold(body: Center(child: Text('اختاري طفل أولاً')));
    }

    // ✅ "المهام المنجزة" = submitted + approved
    final tasksQuery = FirebaseFirestore.instance
        .collection('families')
        .doc(familyId)
        .collection('tasks')
        .where('assignedChildId', isEqualTo: childId)
        .where('status', isEqualTo: 'approved')
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('إنجازاتي'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: tasksQuery.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('ما في مهام منجزة لحد الآن'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final data = docs[i].data();
              final title = (data['title'] ?? 'Task').toString();
              final category = (data['category'] ?? '').toString();
              final points = (data['points'] ?? 0);
              final status = (data['status'] ?? '').toString();

              final approved = status == 'approved';

              return Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.black.withOpacity(0.06)),
                ),
                child: ListTile(
                  leading: Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: (approved ? Colors.green : Colors.orange)
                          .withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      approved ? Icons.verified : Icons.timelapse,
                    ),
                  ),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      if (category.isNotEmpty) category,
                      'Points: $points',
                      approved ? '✅ Approved' : '🕒 Waiting approval',
                    ].join(' • '),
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
