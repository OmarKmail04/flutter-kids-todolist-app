import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ParentRewardsPage extends StatelessWidget {
  const ParentRewardsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final familyId = FirebaseAuth.instance.currentUser!.uid;

    final rewardsRef = FirebaseFirestore.instance
        .collection('families')
        .doc(familyId)
        .collection('rewards')
        .orderBy('minPoints');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rewards (Milestones)'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddRewardDialog(context, familyId),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: rewardsRef.snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));

          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) return const Center(child: Text('No rewards yet'));

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final doc = docs[i];
              final d = doc.data();
              final title = (d['title'] ?? '').toString();
              final minPoints = (d['minPoints'] ?? 0);
              final isActive = (d['isActive'] ?? true) == true;

              return Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.black.withOpacity(0.06)),
                ),
                child: ListTile(
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('Unlock at: $minPoints points'),
                  trailing: Switch(
                    value: isActive,
                    onChanged: (v) => doc.reference.update({'isActive': v}),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showAddRewardDialog(BuildContext context, String familyId) {
    final titleC = TextEditingController();
    final descC = TextEditingController();
    final minPointsC = TextEditingController(text: '50');
    final imageC = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Reward'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleC, decoration: const InputDecoration(labelText: 'Title')),
              const SizedBox(height: 10),
              TextField(controller: descC, decoration: const InputDecoration(labelText: 'Description (optional)')),
              const SizedBox(height: 10),
              TextField(
                controller: minPointsC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Min Points (unlock at)'),
              ),
              const SizedBox(height: 10),
              TextField(controller: imageC, decoration: const InputDecoration(labelText: 'Image URL (optional)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final title = titleC.text.trim();
              final minPoints = int.tryParse(minPointsC.text.trim()) ?? -1;

              if (title.isEmpty || minPoints < 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Enter valid title & min points')),
                );
                return;
              }

              await FirebaseFirestore.instance
                  .collection('families')
                  .doc(familyId)
                  .collection('rewards')
                  .add({
                'title': title,
                'description': descC.text.trim().isEmpty ? null : descC.text.trim(),
                'minPoints': minPoints,
                'imageUrl': imageC.text.trim().isEmpty ? null : imageC.text.trim(),
                'isActive': true,
                'createdAt': FieldValue.serverTimestamp(),
              });

              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
