import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/session_provider.dart';
import '../../../core/constants/colors.dart';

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
      return Scaffold(
        backgroundColor: AppColors.bgTop,
        appBar: _appBar(),
        body: const Center(child: Text('Pick a player first')),
      );
    }

    final db = FirebaseFirestore.instance;

    final childRef = db
        .collection('families')
        .doc(familyId)
        .collection('children')
        .doc(childId);

    final rewardsQuery = db
        .collection('families')
        .doc(familyId)
        .collection('rewards')
        .where('isActive', isEqualTo: true)
        .orderBy('minPoints');

    final unlocksRef = db
        .collection('families')
        .doc(familyId)
        .collection('children')
        .doc(childId)
        .collection('reward_unlocks');

    return Scaffold(
      backgroundColor: AppColors.bgTop,
      appBar: _appBar(),
      body: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            boxShadow: [
              BoxShadow(
                blurRadius: 18,
                offset: const Offset(0, -8),
                color: Colors.black.withOpacity(0.05),
              ),
            ],
          ),
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: childRef.snapshots(),
            builder: (context, childSnap) {
              if (!childSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final childData = childSnap.data!.data() ?? {};
              final points = (childData['points'] ?? 0) as num;
              final childPoints = points.toInt();

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: rewardsQuery.snapshots(),
                builder: (context, rewardsSnap) {
                  if (!rewardsSnap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final rewardDocs = rewardsSnap.data!.docs;
                  if (rewardDocs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: _EmptyRewardsCard(),
                    );
                  }

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: unlocksRef.snapshots(),
                    builder: (context, unlocksSnap) {
                      if (!unlocksSnap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final unlockMap = <String, Map<String, dynamic>>{};
                      for (final d in unlocksSnap.data!.docs) {
                        unlockMap[d.id] = d.data();
                      }

                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                        children: [
                          _PointsHeader(points: childPoints),
                          const SizedBox(height: 14),

                          ...rewardDocs.map((doc) {
                            final r = doc.data();
                            final rewardId = doc.id;

                            final title = (r['title'] ?? 'Reward').toString();
                            final minPoints =
                            ((r['minPoints'] ?? 0) as num).toInt();

                            final imageUrl = r['imageUrl'];
                            final hasImage =
                                imageUrl is String && imageUrl.isNotEmpty;

                            final isUnlocked =
                            unlockMap.containsKey(rewardId);

                            final progress = minPoints == 0
                                ? 1.0
                                : (childPoints / minPoints)
                                .clamp(0.0, 1.0);

                            final remaining =
                            (minPoints - childPoints).clamp(0, 999999);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _RewardCard(
                                title: title,
                                minPoints: minPoints,
                                progress: progress,
                                remaining: remaining,
                                isUnlocked: isUnlocked,
                                imageUrl: hasImage ? imageUrl : null,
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
        ),
      ),
    );
  }

  static AppBar _appBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: const BackButton(color: AppColors.textDark),
      title: const Text(
        'My Rewards 🎁',
        style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.2),
      ),
      centerTitle: true,
      actions: const [SizedBox(width: 6)],
    );
  }
}

/* ============================== UI PARTS ============================== */

class _PointsHeader extends StatelessWidget {
  final int points;
  const _PointsHeader({required this.points});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.sheet,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: const Center(child: Text('⭐', style: TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Stars',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                '$points ⭐',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  final String title;
  final int minPoints;
  final double progress;
  final int remaining;
  final bool isUnlocked;
  final String? imageUrl;

  const _RewardCard({
    required this.title,
    required this.minPoints,
    required this.progress,
    required this.remaining,
    required this.isUnlocked,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isUnlocked ? 1 : 0.55,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(
              blurRadius: 14,
              offset: const Offset(0, 10),
              color: Colors.black.withOpacity(0.04),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: AppColors.primary.withOpacity(0.12),
                border: Border.all(color: AppColors.divider),
                image: imageUrl != null
                    ? DecorationImage(
                  image: NetworkImage(imageUrl!),
                  fit: BoxFit.cover,
                )
                    : null,
              ),
              child: imageUrl == null
                  ? Center(
                child: Text(
                  isUnlocked ? '🎁' : '🔒',
                  style: const TextStyle(fontSize: 26),
                ),
              )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(

                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: AppColors.fieldBorder,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isUnlocked
                            ? AppColors.success
                            : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _MiniChip(
                        icon: Icons.star_rounded,
                        text: 'Unlocks at $minPoints stars',
                      ),
                      if (!isUnlocked)
                        _MiniChip(
                          icon: Icons.flag_rounded,
                          text: '$remaining to go',
                        ),
                      if (isUnlocked)
                        const _MiniChip(
                          icon: Icons.check_circle,
                          text: 'Unlocked!',
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MiniChip({
    required this.icon,
    required this.text,
  });

  const _MiniChip.check({
    super.key,
    required this.text,
  }) : icon = Icons.check_circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.sheet,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRewardsCard extends StatelessWidget {
  const _EmptyRewardsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sheet,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.divider),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.divider),
              ),
              child: const Center(
                child: Text('🎁', style: TextStyle(fontSize: 28)),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'No rewards yet…',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ask your parent to add rewards',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
