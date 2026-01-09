import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

// ✅ عدّلي اسم الباكيج إذا مختلف عندك
import 'package:finalproject/services/reward_service.dart';

class ParentChildSubmissionsPage extends StatefulWidget {
  final String familyId;
  final String childId;
  final String childName;

  const ParentChildSubmissionsPage({
    super.key,
    required this.familyId,
    required this.childId,
    required this.childName,
  });

  @override
  State<ParentChildSubmissionsPage> createState() =>
      _ParentChildSubmissionsPageState();
}

class _ParentChildSubmissionsPageState
    extends State<ParentChildSubmissionsPage> {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _submissionsRef => _db
      .collection('families')
      .doc(widget.familyId)
      .collection('submissions');

  CollectionReference<Map<String, dynamic>> get _tasksRef => _db
      .collection('families')
      .doc(widget.familyId)
      .collection('tasks');

  DocumentReference<Map<String, dynamic>> get _childRef => _db
      .collection('families')
      .doc(widget.familyId)
      .collection('children')
      .doc(widget.childId);

  void _showImageDialog(String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.network(url, fit: BoxFit.cover),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إغلاق'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _approveSubmission({
    required String submissionId,
    required String taskId,
  }) async {
    final submissionRef = _submissionsRef.doc(submissionId);
    final taskRef = _tasksRef.doc(taskId);

    int? newPoints; // ✅ سنحسبها داخل الترانزاكشن

    await _db.runTransaction((tx) async {
      final submissionSnap = await tx.get(submissionRef);
      if (!submissionSnap.exists) return;

      final submission = submissionSnap.data() as Map<String, dynamic>;
      final status = (submission['status'] ?? 'submitted').toString();
      final childId = (submission['childId'] ?? '').toString();

      // حماية: ما نعيد الموافقة
      if (status != 'submitted') return;
      if (childId != widget.childId) return;

      final taskSnap = await tx.get(taskRef);
      if (!taskSnap.exists) return;

      final task = taskSnap.data() as Map<String, dynamic>;
      final assignedChildId = (task['assignedChildId'] ?? '').toString();
      if (assignedChildId != widget.childId) return;

      // نقاط المهمة
      final taskPointsNum = (task['points'] ?? 0) as num;
      final taskPoints = taskPointsNum.toInt();

      // ✅ اقرأ نقاط الطفل الحالية
      final childSnap = await tx.get(_childRef);
      final childData = childSnap.data() as Map<String, dynamic>?;
      final currentPointsNum = (childData?['points'] ?? 0) as num;
      final currentPoints = currentPointsNum.toInt();

      // ✅ احسب النقاط الجديدة
      newPoints = currentPoints + taskPoints;

      // 1) approve submission
      tx.update(submissionRef, {
        'status': 'approved',
        'reviewedAt': Timestamp.now(),
      });

      // 2) approve task
      tx.update(taskRef, {
        'status': 'approved',
        'approvedAt': Timestamp.now(),
      });

      // 3) update child points (بدل increment عشان نعرف القيمة الجديدة)
      tx.update(_childRef, {
        'points': newPoints,
      });
    });

    // إذا الترانزاكشن ما عملت شيء (مثلاً status مش submitted)
    if (newPoints == null) return;

    // ✅ Unlock milestone rewards (بدون خصم)
    try {
      await RewardService.unlockEligibleRewards(
        familyId: widget.familyId,
        childId: widget.childId,
        childPoints: newPoints!,
      );
      debugPrint('✅ Rewards unlocked check done. points=$newPoints');
    } catch (e, st) {
      debugPrint('❌ RewardService failed: $e');
      debugPrint('$st');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reward error: $e')),
        );
      }
    }


    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تمت الموافقة ✅ النقاط أصبحت: $newPoints'),
      ),
    );
  }

  Future<void> _rejectSubmission({
    required String submissionId,
    required String taskId,
  }) async {
    final submissionRef = _submissionsRef.doc(submissionId);
    final taskRef = _tasksRef.doc(taskId);

    await _db.runTransaction((tx) async {
      final submissionSnap = await tx.get(submissionRef);
      if (!submissionSnap.exists) return;

      final submission = submissionSnap.data() as Map<String, dynamic>;
      final status = (submission['status'] ?? 'submitted').toString();
      final childId = (submission['childId'] ?? '').toString();

      if (status != 'submitted') return;
      if (childId != widget.childId) return;

      tx.update(submissionRef, {
        'status': 'rejected',
        'reviewedAt': Timestamp.now(),
      });

      tx.update(taskRef, {
        'status': 'assigned',
        'submittedAt': FieldValue.delete(),
      });
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم الرفض ❌ ورجعت المهمة للطفل')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _submissionsRef
        .where('childId', isEqualTo: widget.childId)
        .where('status', isEqualTo: 'submitted')
        .orderBy('submittedAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: Text('تسليمات ${widget.childName}'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query.snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }

          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('لا يوجد تسليمات بانتظار الموافقة'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final sDoc = docs[i];
              final s = sDoc.data();

              final taskId = (s['taskId'] ?? '').toString();
              final imageUrl = s['imageUrl'];
              final hasImage = imageUrl is String && imageUrl.isNotEmpty;

              return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                future: _tasksRef.doc(taskId).get(),
                builder: (context, tSnap) {
                  final taskData = tSnap.data?.data();
                  final title = (taskData?['title'] ?? 'مهمة').toString();
                  final points = (taskData?['points'] ?? 0);

                  return Card(
                    child: ListTile(
                      title: Text(title),
                      subtitle: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text('النقاط: $points'),
                          Text(hasImage ? '🖼️ مع صورة' : 'بدون صورة'),
                        ],
                      ),
                      onTap: () {
                        if (hasImage) _showImageDialog(imageUrl);
                      },
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'رفض',
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () => _rejectSubmission(
                              submissionId: sDoc.id,
                              taskId: taskId,
                            ),
                          ),
                          IconButton(
                            tooltip: 'موافقة',
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () => _approveSubmission(
                              submissionId: sDoc.id,
                              taskId: taskId,
                            ),
                          ),
                        ],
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
}
