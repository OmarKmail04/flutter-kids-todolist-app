import 'package:finalproject/features/child/pages/child_achievements_list_page.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lottie/lottie.dart';

class ChildHomePage extends StatefulWidget {
  const ChildHomePage({super.key});

  @override
  State<ChildHomePage> createState() => _ChildHomePageState();
}

class _ChildHomePageState extends State<ChildHomePage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final user = FirebaseAuth.instance.currentUser;
  int _totalPoints = 0;
  int _completedAchievements = 0;

  @override
  void initState() {
    super.initState();
    _loadChildData();
  }

  Future<void> _loadChildData() async {
    if (user == null) return;

    final snapshot = await _firestore
        .collection('achievements')
        .where('childId', isEqualTo: user!.uid)
        .get();

    int total = 0;
    int completed = 0;

    for (var doc in snapshot.docs) {
      final data = doc.data();
      if (data['completed'] == true) {
        total += ((data['points'] as num?)?.toInt() ?? 0);
        completed++;
      }
    }

    setState(() {
      _totalPoints = total;
      _completedAchievements = completed;
    });
  }

  // اختيار أنيميشن النمر حسب الإنجازات
  String _getTigerAnimation() {
    if (_completedAchievements == 0) {
      return 'assets/animations/tiger_sad.json';
    } else if (_completedAchievements < 3) {
      return 'assets/animations/tiger_happy.json';
    } else {
      return 'assets/animations/tiger_excited.json';
    }
  }

  // رسالة التشجيع حسب النقاط
  String _getMotivationMessage() {
    if (_totalPoints == 0) {
      return 'لنبدأ رحلة الإنجازات معاً! 🚀';
    } else if (_totalPoints < 20) {
      return 'أحسنت! أنت على الطريق الصحيح 🌟';
    } else if (_totalPoints < 50) {
      return 'مذهل! أنت بطلاً حقيقياً 🏆';
    } else {
      return 'أسطورة! واصل التقدم 💫';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7FF),
      appBar: AppBar(
        title: const Text('مرحباً يا بطل! 👋'),
        backgroundColor: const Color(0xFF4A6FA5),
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(25),
          ),
        ),actions: [
        IconButton(
          icon: const Icon(Icons.logout),
          color: Colors.white,
          onPressed: () async {
            await FirebaseAuth.instance.signOut();
          },
        ),

      ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // النمر المتحرك
            Container(
              height: 220,
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF6A8BC2), Color(0xFF4A6FA5)],
                ),
                borderRadius: BorderRadius.
                circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Lottie.asset(
                      _getTigerAnimation(),
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _getMotivationMessage(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            // بطاقة الإحصائيات
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  // بطاقة النقاط
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.star_rounded,
                      title: 'نقاطي',
                      value: '$_totalPoints',
                      color: const Color(0xFFFFD166),
                      iconColor: Colors.amber,
                    ),
                  ),
                  const SizedBox(width: 15),
                  // بطاقة الإنجازات المكتملة
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.check_circle_rounded,
                      title: 'مكتملة',
                      value: '$_completedAchievements',
                      color: const Color(0xFF8AC926),
                      iconColor: Colors.green,
                    ),
                  ),
                ],
              ),
            ),

            // زر الذهاب للإنجازات
            Container(
              margin: const EdgeInsets.all(20),
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChildAchievementsListPage(
                        childId: user!.uid,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.emoji_events_rounded),
                label: const Text(
                  'رؤية جميع إنجازاتي',
                  style: TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A6FA5),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 30,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 5,
                ),
              ),
            ),

            // تصنيفات الإنجازات
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '📂 التصنيفات',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A6FA5),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _buildCategoryChip('📚 مدرسة', Icons.school, Colors.blue),
                      _buildCategoryChip('🕌 صلاة', Icons.mosque, Colors.green),
                      _buildCategoryChip('🧼 نظافة', Icons.clean_hands, Colors.orange),
                      _buildCategoryChip('⚽ رياضة', Icons.sports_soccer, Colors.red),
                      _buildCategoryChip('🎨 فنون', Icons.palette, Colors.purple),
                      _buildCategoryChip('🌟 سلوك', Icons.star, Colors.amber),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // دالة بناء بطاقة الإحصاء
  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 30, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // دالة بناء تصنيف
  Widget _buildCategoryChip(String label, IconData icon, Color color) {
    return Chip(
      label: Text(label),
      avatar: Icon(icon, size: 18),
      backgroundColor: color.withOpacity(0.1),
      labelStyle: TextStyle(color: color),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color.withOpacity(0.3)),
      ),
    );
  }
}