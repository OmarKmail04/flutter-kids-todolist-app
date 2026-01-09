import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/session_provider.dart';

class ChildRewardsPage extends StatelessWidget {
  const ChildRewardsPage({super.key});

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

    final childRef = FirebaseFirestore.instance
        .collection('families')
        .doc(familyId)
        .collection('children')
        .doc(childId);

    final rewardsQuery = FirebaseFirestore.instance
        .collection('families')
        .doc(familyId)
        .collection('rewards')
        .where('isActive', isEqualTo: true)
        .orderBy('minPoints'); // ✅ ترتيب حسب العتبة

    final unlocksRef = FirebaseFirestore.instance
        .collection('families')
        .doc(familyId)
        .collection('children')
        .doc(childId)
        .collection('reward_unlocks');

    return Scaffold(
      appBar: AppBar(
        title: const Text('هداياي 🎁'),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: childRef.snapshots(),
        builder: (context, childSnap) {
          if (childSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (childSnap.hasError) {
            return Center(child: Text('Error: ${childSnap.error}'));
          }

          final childData = childSnap.data?.data();
          final pointsNum = (childData?['points'] ?? 0) as num;
          final childPoints = pointsNum.toInt();

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: rewardsQuery.snapshots(),
            builder: (context, rewardsSnap) {
              if (rewardsSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (rewardsSnap.hasError) {
                return Center(child: Text('Error: ${rewardsSnap.error}'));
              }

              final rewardDocs = rewardsSnap.data?.docs ?? [];
              if (rewardDocs.isEmpty) {
                return const Center(child: Text('لا يوجد هدايا مضافة بعد'));
              }

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: unlocksRef.snapshots(), // ✅ بدون orderBy لتجنب index غالباً
                builder: (context, unlocksSnap) {
                  if (unlocksSnap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (unlocksSnap.hasError) {
                    return Center(child: Text('Error: ${unlocksSnap.error}'));
                  }

                  // ✅ خريطة: rewardId -> unlock data
                  final unlockMap = <String, Map<String, dynamic>>{};
                  for (final d in (unlocksSnap.data?.docs ?? [])) {
                    unlockMap[d.id] = d.data();
                  }

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // ✅ Header صغير يبين نقاط الطفل
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(color: Colors.black.withOpacity(0.06)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                height: 44,
                                width: 44,
                                decoration: BoxDecoration(
                                  color: Colors.amber.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.star),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('نقاطك الحالية',
                                        style: TextStyle(fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 4),
                                    Text('$childPoints ⭐',
                                        style: const TextStyle(
                                            fontSize: 18, fontWeight: FontWeight.w900)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // ✅ قائمة الهدايا (مفتوح/مقفول)
                      ...rewardDocs.map((rewardDoc) {
                        final r = rewardDoc.data();
                        final rewardId = rewardDoc.id;

                        final title = (r['title'] ?? 'Reward').toString();
                        final minPointsNum = (r['minPoints'] ?? 0) as num;
                        final minPoints = minPointsNum.toInt();

                        final imageUrl = r['imageUrl'];
                        final hasImage = imageUrl is String && imageUrl.isNotEmpty;

                        final isUnlocked = unlockMap.containsKey(rewardId);
                        final remaining = (minPoints - childPoints);
                        final progress = minPoints == 0
                            ? 1.0
                            : (childPoints / minPoints).clamp(0.0, 1.0);

                        final unlockedAtTs = unlockMap[rewardId]?['unlockedAt'];
                        final unlockedAt = unlockedAtTs is Timestamp
                            ? unlockedAtTs.toDate()
                            : null;

                        return Opacity(
                          opacity: isUnlocked ? 1.0 : 0.55,
                          child: Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: BorderSide(color: Colors.black.withOpacity(0.06)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Container(
                                    height: 56,
                                    width: 56,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: Colors.purple.withOpacity(0.10),
                                      image: hasImage
                                          ? DecorationImage(
                                        image: NetworkImage(imageUrl),
                                        fit: BoxFit.cover,
                                      )
                                          : null,
                                    ),
                                    child: hasImage
                                        ? null
                                        : Icon(
                                      isUnlocked
                                          ? Icons.card_giftcard
                                          : Icons.lock,
                                      size: 30,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                title,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            _Badge(
                                              text: isUnlocked ? 'مفتوحة ✅' : 'مقفولة 🔒',
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),

                                        // ✅ تقدم نحو فتح الهدية
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(999),
                                          child: LinearProgressIndicator(
                                            value: progress,
                                            minHeight: 8,
                                          ),
                                        ),
                                        const SizedBox(height: 8),

                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            _Chip(
                                              icon: Icons.star,
                                              text: 'تفتح عند $minPoints نقطة',
                                            ),
                                            if (!isUnlocked)
                                              _Chip(
                                                icon: Icons.flag,
                                                text: 'باقي $remaining نقطة',
                                              ),
                                            if (isUnlocked && unlockedAt != null)
                                              _Chip(
                                                icon: Icons.schedule,
                                                text:
                                                '${unlockedAt.year}/${unlockedAt.month.toString().padLeft(2, '0')}/${unlockedAt.day.toString().padLeft(2, '0')}',
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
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

class _Chip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Chip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.04),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;

  const _Badge({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.06),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }
}
