import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChildAchievementsListPage extends StatefulWidget {
  final String childId;
  final String familyId;

  const ChildAchievementsListPage({super.key, required this.childId,required this.familyId});

  @override
  State<ChildAchievementsListPage> createState() =>
      _ChildAchievementsListPageState();
}

class _ChildAchievementsListPageState
    extends State<ChildAchievementsListPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _selectedCategory = 'الكل';

  // قائمة التصنيفات
  final Map<String, Map<String, dynamic>> _categories = {
    'الكل': {'icon': Icons.all_inclusive, 'color': Colors.grey},
    'study': {'icon': Icons.school, 'color': Colors.blue, 'label': '📚 مدرسة'},
    'prayer': {'icon': Icons.mosque, 'color': Colors.green, 'label': '🕌 صلاة'},
    'hygiene': {
      'icon': Icons.clean_hands,
      'color': Colors.orange,
      'label': '🧼 نظافة'
    },
    'sports': {
      'icon': Icons.sports_soccer,
      'color': Colors.red,
      'label': '⚽ رياضة'
    },
    'art': {'icon': Icons.palette, 'color': Colors.purple, 'label': '🎨 فنون'},
    'behavior': {'icon': Icons.star, 'color': Colors.amber, 'label': '🌟 سلوك'},
    'other': {'icon': Icons.category, 'color': Colors.brown, 'label': '📌 أخرى'},
  };

  // عرض الصورة
  void _showImageDialog(String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FBFF),
      appBar: AppBar(
        title: const Text('إنجازاتي 🏆'),
        backgroundColor: const Color(0xFF4A6FA5),
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(25),
          ),
        ),
      ),
      body: Column(
        children: [
          // فلاتر التصنيفات
          Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _categories.entries.map((entry) {
                final category = entry.key;
                final data = entry.value;
                final isSelected = _selectedCategory == category;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(
                      category == 'الكل' ? category : data['label'] ?? category,
                      style: TextStyle(
                        color: isSelected ? Colors.white : data['color'],
                      ),
                    ),
                    avatar: Icon(
                      data['icon'],
                      size: 18,
                      color: isSelected ? Colors.white : data['color'],
                    ),
                    selected: isSelected,
                    backgroundColor: Colors.white,
                    selectedColor: data['color'],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? data['color'] : Colors.grey[300]!,
                        width: isSelected ? 0 : 1,
                      ),
                    ),
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          // قائمة الإنجازات
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _selectedCategory == 'الكل'
                  ? _firestore
                  .collection('achievements')
                  .where('childId', isEqualTo: widget.childId)
                  .orderBy('createdAt', descending: true)
                  .snapshots()
                  : _firestore
                  .collection('achievements')
                  .where('childId', isEqualTo: widget.childId)
                  .where('category', isEqualTo: _selectedCategory)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: Theme.of(context).primaryColor,
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.emoji_events_outlined,
                          size: 80,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'لا توجد إنجازات في هذا التصنيف',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final achievements = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: achievements.length,
                  itemBuilder: (context, index) {
                    final achievement = achievements[index];
                    final data = achievement.data() as Map<String, dynamic>;

                    final isCompleted = data['completed'] ?? false;
                    final points = data['points'] ?? 0;
                    final category = data['category'] ?? 'other';
                    final categoryData = _categories[category] ?? _categories['other']!;
                    final hasImage = data['imageUrl'] != null;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 3,
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: categoryData['color'].withOpacity(0.1),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: categoryData['color'].withOpacity(0.3),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                categoryData['icon'],
                                color: categoryData['color'],
                                size: 24,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$points',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: categoryData['color'],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        title: Text(
                          data['title'] ?? 'بدون عنوان',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            decoration: isCompleted
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                            color: isCompleted ? Colors.grey : Colors.black,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: categoryData['color'].withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    categoryData['label'] ?? category,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: categoryData['color'],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Icon(
                                  isCompleted
                                      ? Icons.check_circle
                                      : Icons.pending,
                                  color: isCompleted ? Colors.green : Colors.orange,
                                  size: 20,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isCompleted ? 'مكتمل' : 'قيد التنفيذ',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                    isCompleted ? Colors.green : Colors.orange,
                                  ),
                                ),
                              ],
                            ),
                            if (hasImage) ...[
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () => _showImageDialog(data['imageUrl']!),
                                child: Container(
                                  height: 150,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(15),
                                    image: DecorationImage(
                                      image: NetworkImage(data['imageUrl']!),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(15),
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withOpacity(0.6),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                    alignment: Alignment.bottomLeft,
                                    padding: const EdgeInsets.all(12),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.photo, color: Colors.white, size: 16),
                                        SizedBox(width: 6),
                                        Text(
                                          'انقر لعرض الصورة',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}