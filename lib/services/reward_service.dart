import 'package:cloud_firestore/cloud_firestore.dart';

class RewardService {
  static Future<void> unlockEligibleRewards({
    required String familyId,
    required String childId,
    required int childPoints,
  }) async {
    final db = FirebaseFirestore.instance;

    final rewardsSnap = await db
        .collection('families')
        .doc(familyId)
        .collection('rewards')
        .where('isActive', isEqualTo: true)
        .where('minPoints', isLessThanOrEqualTo: childPoints)
        .get();

    if (rewardsSnap.docs.isEmpty) return;

    final unlocksRef = db
        .collection('families')
        .doc(familyId)
        .collection('children')
        .doc(childId)
        .collection('reward_unlocks');

    final batch = db.batch();

    for (final rewardDoc in rewardsSnap.docs) {
      final r = rewardDoc.data();
      final unlockDocRef = unlocksRef.doc(rewardDoc.id);

      final exists = await unlockDocRef.get();
      if (exists.exists) continue;

      batch.set(unlockDocRef, {
        'rewardId': rewardDoc.id,
        'title': r['title'],
        'minPoints': r['minPoints'],
        'imageUrl': r['imageUrl'],
        'unlockedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }
}
