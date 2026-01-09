import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';
import '../../../providers/session_provider.dart';

class ChildDashboardPage extends StatelessWidget {
  const ChildDashboardPage({super.key});

  Future<void> _logoutAndReset(BuildContext context) async {
    await context.read<SessionProvider>().clearAll();
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final familyId = FirebaseAuth.instance.currentUser?.uid;
    final childId = context.watch<SessionProvider>().lastChildId;

    // لو مش مسجّل دخول
    if (familyId == null) {
      return const Scaffold(
        body: Center(child: Text('Not logged in')),
      );
    }

    // لو ما في طفل مختار
    if (childId == null || childId.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('لوحة الطفل'),
          actions: [
            IconButton(
              tooltip: 'تسجيل خروج',
              icon: const Icon(Icons.logout),
              onPressed: () => _logoutAndReset(context),
            ),
          ],
        ),
        body: const Center(
          child: Text('اختاري طفل أولاً'),
        ),
      );
    }

    final childDocRef = FirebaseFirestore.instance
        .collection('families')
        .doc(familyId)
        .collection('children')
        .doc(childId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة الطفل'),
        centerTitle: true,
        actions: [
          // ✅ خليت بس زر تسجيل خروج (شلت switch/test)
          IconButton(
            tooltip: 'تسجيل خروج',
            icon: const Icon(Icons.logout),
            onPressed: () => _logoutAndReset(context),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: childDocRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final data = snapshot.data?.data();
          final childName = (data?['name'] ?? 'Child').toString();
          final points = (data?['points'] ?? 0);

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // ✅✅✅ (1) الجزء العلوي: أنيميشن النمر + ترحيب
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        colors: [
                          Colors.orange.withOpacity(0.25),
                          Colors.purple.withOpacity(0.12),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 160,
                          child: Lottie.asset(
                            'assets/animations/CuteTiger.json',
                            repeat: true,
                            fit: BoxFit.contain,
                          ),
                        ),

                        const SizedBox(height: 10),
                        Text(
                          'Hi $childName 👋',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'جاهز ننجز مهام اليوم؟ 💪',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ✅✅✅ (2) كرت النقاط
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.black.withOpacity(0.06)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            height: 48,
                            width: 48,
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.star, size: 28),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'رصيد النقاط',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$points ⭐',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ✅✅✅ (3) زر مهامي بشكل مرتب (شلت test + switch)
                  Card(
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
                          color: Colors.blue.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.list_alt),
                      ),
                      title: const Text(
                        'مهامي',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text('شوف المهام المسندة إلك وسلّمها'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(context, '/child_tasks'),
                    ),
                  ),

                  const SizedBox(height: 14),

// ✅✅✅ زر إنجازاتي => ينقل على المهام المنجزة
                  Card(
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
                          color: Colors.purple.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.emoji_events),
                      ),
                      title: const Text(
                        'إنجازاتي',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text('شوف المهام اللي خلصتها'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(context, '/child_completed_tasks'),
                    ),
                  ),
                  Card(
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
                          color: Colors.purple.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.card_giftcard),
                      ),
                      title: const Text(
                        'هداياي 🎁',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text('شوف الهدايا اللي فتحتها بالنقاط'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(context, '/child_rewards'),
                    ),
                  ),




                  // ✅ زر تسجيل الخروج (اختياري — مرتب)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _logoutAndReset(context),
                      icon: const Icon(Icons.logout),
                      label: const Text('تسجيل الخروج'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
