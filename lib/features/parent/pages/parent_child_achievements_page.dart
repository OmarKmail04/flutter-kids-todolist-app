import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;

// تصنيفات الإنجازات
enum AchievementCategory {
  study('📚 مدرسة', Icons.school),
  prayer('🕌 صلاة', Icons.mosque),
  hygiene('🧼 نظافة', Icons.clean_hands),
  sports('⚽ رياضة', Icons.sports_soccer),
  art('🎨 فنون', Icons.palette),
  behavior('🌟 سلوك', Icons.star),
  other('📌 أخرى', Icons.category);

  final String label;
  final IconData icon;

  const AchievementCategory(this.label, this.icon);
}

class ChildAchievementsPage extends StatefulWidget {
  final String familyId;
  final String childId;
  final String childName;


  const ChildAchievementsPage({
    super.key,
    required this.familyId,
    required this.childId,
    required this.childName,
  });

  @override
  State<ChildAchievementsPage> createState() => _ChildAchievementsPageState();
}

class _ChildAchievementsPageState extends State<ChildAchievementsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  AchievementCategory _selectedCategory = AchievementCategory.study;
  bool _uploading = false;
  CollectionReference<Map<String, dynamic>> get _achievementsRef =>
      _firestore
          .collection('families')
          .doc(widget.familyId)
          .collection('children')
          .doc(widget.childId)
          .collection('achievements');

  // اختر صورة من المعرض
  Future<void> _pickImage(StateSetter setState) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _selectedImage = File(image.path);
      });
    }
  }


  // رفع الصورة لـ ImgBB API
  Future<String?> _uploadImageToImgBB() async {
    if (_selectedImage == null) return null;

    try {
      final url = Uri.parse('https://api.imgbb.com/1/upload');
      final request = http.MultipartRequest('POST', url);

      const apiKey = 'e09114e383ebe65fbce890355825203b';
      request.fields['key'] = apiKey;

      request.files.add(await http.MultipartFile.fromPath(
        'image',
        _selectedImage!.path,
        filename: path.basename(_selectedImage!.path),
      ));

      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      final jsonData = json.decode(responseData);

      if (jsonData['success'] == true) {
        return jsonData['data']['url']?.toString();
      }
      return null;
    } catch (e) {
      return null;
    }
  }


  // إضافة إنجاز جديد
  Future<void> _addAchievement() async {
    final titleController = TextEditingController();
    final pointsController = TextEditingController();

    // reset
    _selectedImage = null;
    _selectedCategory = AchievementCategory.study;
    _uploading = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('إضافة إنجاز جديد'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<AchievementCategory>(
                    value: _selectedCategory,
                    items: AchievementCategory.values
                        .map((category) => DropdownMenuItem(
                      value: category,
                      child: Row(
                        children: [
                          Icon(category.icon, size: 20),
                          const SizedBox(width: 8),
                          Text(category.label),
                        ],
                      ),
                    ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _selectedCategory = value);
                    },
                    decoration: const InputDecoration(labelText: 'التصنيف'),
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'اسم الإنجاز',
                      hintText: 'مثال: قراءة قصة',
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: pointsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'النقاط',
                      hintText: 'مثال: 10',
                    ),
                  ),
                  const SizedBox(height: 16),

                  ElevatedButton.icon(
                    onPressed: _uploading ? null : () => _pickImage(setState),
                    icon: const Icon(Icons.photo),
                    label: const Text('اختر صورة'),
                  ),
                  const SizedBox(height: 8),

                  if (_selectedImage != null)
                    Column(
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: DecorationImage(
                              image: FileImage(_selectedImage!),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'سيتم رفع الصورة إلى ImgBB',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                        TextButton(
                          onPressed: _uploading
                              ? null
                              : () => setState(() => _selectedImage = null),
                          child: const Text('إزالة الصورة'),
                        ),
                      ],
                    ),

                  if (_uploading) ...[
                    const SizedBox(height: 16),
                    const CircularProgressIndicator(),
                    const SizedBox(height: 8),
                    const Text('جاري رفع الصورة...'),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: _uploading ? null : () => Navigator.pop(context),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: _uploading
                    ? null
                    : () async {
                  final title = titleController.text.trim();
                  final pointsStr = pointsController.text.trim();

                  if (title.isEmpty || pointsStr.isEmpty) {
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(content: Text('أدخل اسم الإنجاز والنقاط')),
                    );
                    return;
                  }

                  final points = int.tryParse(pointsStr);
                  if (points == null) {
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(content: Text('النقاط لازم تكون رقم')),
                    );
                    return;
                  }

                  setState(() => _uploading = true);

                  String? imageUrl;
                  if (_selectedImage != null) {
                    imageUrl = await _uploadImageToImgBB();
                    if (imageUrl == null) {
                      setState(() => _uploading = false);
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text('فشل رفع الصورة. جرب مرة أخرى'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                  }

                  await _achievementsRef.add({
                    'title': title,
                    'points': points,
                    'category': _selectedCategory.name,
                    'imageUrl': imageUrl,
                    'createdAt': Timestamp.now(),
                    'completed': false,
                  });

                  if (!mounted) return;
                  Navigator.pop(context);
                },
                child: const Text('إضافة'),
              ),
            ],
          );
        },
      ),
    );
  }


  // حذف إنجاز
  Future<void> _deleteAchievement(String achievementId) async {
    await _achievementsRef.doc(achievementId).delete();

  }

  // تحديث حالة الإنجاز
  Future<void> _toggleAchievement(
      String achievementId, bool currentStatus) async {
    await _achievementsRef.doc(achievementId).update({
      'completed': !currentStatus,
    });

  }

  // عرض الصورة في Dialog
  void _showImageDialog(String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.network(imageUrl, fit: BoxFit.cover),
              const SizedBox(height: 16),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('إنجازات ${widget.childName}'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addAchievement,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _achievementsRef
            .orderBy('createdAt', descending: true)
            .snapshots(),

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('لا يوجد إنجازات بعد'),
            );
          }

          final achievements = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: achievements.length,
            itemBuilder: (context, index) {
              final achievement = achievements[index];
              final data = achievement.data() as Map<String, dynamic>;

              final isCompleted = data['completed'] ?? false;
              final points = data['points'] ?? 0;
              final categoryName = data['category'] ?? 'other';
              final category = AchievementCategory.values.firstWhere(
                    (cat) => cat.name == categoryName,
                orElse: () => AchievementCategory.other,
              );
              final imageUrl = data['imageUrl'];
              final hasImage = imageUrl is String && imageUrl.isNotEmpty;

              return Card(
                color: isCompleted ? Colors.green[50] : null,
                child: ListTile(
                  // ✅ خليه يسمح بارتفاع أكبر للنصوص
                  isThreeLine: true,
                  dense: false,

                  // ✅ صغر مساحة الـleading عشان ما يرفع ارتفاع الـTile
                  minLeadingWidth: 24,

                  leading: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min, // ✅ مهم
                    children: [
                      Checkbox(
                        value: isCompleted,
                        onChanged: (value) => _toggleAchievement(achievement.id, isCompleted),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, // ✅ يقلل حجم الضغط
                        visualDensity: const VisualDensity(horizontal: -4, vertical: -4), // ✅ يقلل ارتفاعه
                      ),
                      const SizedBox(height: 2),
                      Icon(
                        category.icon,
                        size: 16,
                        color: Colors.blue,
                      ),
                    ],
                  ),

                  title: Text(
                    data['title'] ?? 'بدون عنوان',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      decoration:
                      isCompleted ? TextDecoration.lineThrough : TextDecoration.none,
                    ),
                  ),

                  // ✅ بدل Column استخدم Wrap لتفادي overflow بالارتفاع
                  subtitle: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        'النقاط: $points',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        category.label,
                        style: const TextStyle(fontSize: 12, color: Colors.blue),
                      ),
                      if (hasImage)
                        Text(
                          '🖼️ يوجد صورة',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                    ],
                  ),

                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteAchievement(achievement.id),
                  ),

                  onTap: () {
                    if (hasImage) {
                      _showImageDialog(imageUrl);
                    }
                  },
                ),
              );

            },
          );
        },
      ),
    );
  }
}