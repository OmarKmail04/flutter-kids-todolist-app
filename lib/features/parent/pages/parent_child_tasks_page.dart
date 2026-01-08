import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:finalproject/features/parent/pages/parent_child_submissions_page.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;

enum TaskCategory {
  study('📚 مدرسة', Icons.school),
  prayer('🕌 صلاة', Icons.mosque),
  hygiene('🧼 نظافة', Icons.clean_hands),
  sports('⚽ رياضة', Icons.sports_soccer),
  art('🎨 فنون', Icons.palette),
  behavior('🌟 سلوك', Icons.star),
  other('📌 أخرى', Icons.category);

  final String label;
  final IconData icon;
  const TaskCategory(this.label, this.icon);
}

class ParentChildTasksPage extends StatefulWidget {
  final String familyId;
  final String childId;
  final String childName;

  const ParentChildTasksPage({
    super.key,
    required this.familyId,
    required this.childId,
    required this.childName,
  });

  @override
  State<ParentChildTasksPage> createState() => _ParentChildTasksPageState();
}

class _ParentChildTasksPageState extends State<ParentChildTasksPage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  File? _selectedImage;
  TaskCategory _selectedCategory = TaskCategory.study;
  bool _uploading = false;

  // ✅ tasks under families/{familyId}/tasks
  CollectionReference<Map<String, dynamic>> get _tasksRef => _db
      .collection('families')
      .doc(widget.familyId)
      .collection('tasks');

  Future<void> _pickImage(StateSetter setState) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _selectedImage = File(image.path));
    }
  }

  Future<String?> _uploadImageToImgBB(File file) async {
    try {
      final url = Uri.parse('https://api.imgbb.com/1/upload');
      final request = http.MultipartRequest('POST', url);

      // ⚠️ نفس مفتاحك الحالي
      const apiKey = 'e09114e383ebe65fbce890355825203b';
      request.fields['key'] = apiKey;

      request.files.add(await http.MultipartFile.fromPath(
        'image',
        file.path,
        filename: path.basename(file.path),
      ));

      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      final jsonData = json.decode(responseData);

      if (jsonData['success'] == true) {
        return (jsonData['data']['url']).toString();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _addTaskDialog() async {
    final titleC = TextEditingController();
    final descC = TextEditingController(); // اختياري إذا بدك نص كمان
    final pointsC = TextEditingController(text: "10");

    // reset state for dialog
    _selectedImage = null;
    _selectedCategory = TaskCategory.study;
    _uploading = false;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text('إضافة مهمة لـ ${widget.childName}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ✅ Category
                  DropdownButtonFormField<TaskCategory>(
                    value: _selectedCategory,
                    items: TaskCategory.values
                        .map(
                          (cat) => DropdownMenuItem(
                        value: cat,
                        child: Row(
                          children: [
                            Icon(cat.icon, size: 18),
                            const SizedBox(width: 8),
                            Text(cat.label),
                          ],
                        ),
                      ),
                    )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCategory = v);
                    },
                    decoration: const InputDecoration(labelText: 'تصنيف المهمة'),
                  ),
                  const SizedBox(height: 12),

                  // ✅ Title
                  TextField(
                    controller: titleC,
                    decoration: const InputDecoration(
                      labelText: 'عنوان المهمة',
                      hintText: 'مثال: حل واجب الرياضيات',
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ✅ (Optional) Text description
                  TextField(
                    controller: descC,
                    decoration: const InputDecoration(
                      labelText: 'وصف كتابي (اختياري)',
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ✅ Points
                  TextField(
                    controller: pointsC,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'النقاط'),
                  ),
                  const SizedBox(height: 12),

                  // ✅ Optional image as description
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _uploading ? null : () => _pickImage(setState),
                      icon: const Icon(Icons.photo),
                      label: const Text('إضافة صورة وصف (اختياري)'),
                    ),
                  ),
                  const SizedBox(height: 8),

                  if (_selectedImage != null)
                    Column(
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: DecorationImage(
                              image: FileImage(_selectedImage!),
                              fit: BoxFit.cover,
                            ),
                          ),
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
                    const SizedBox(height: 12),
                    const CircularProgressIndicator(),
                    const SizedBox(height: 6),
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
                  final title = titleC.text.trim();
                  final desc = descC.text.trim();
                  final points = int.tryParse(pointsC.text.trim()) ?? 0;

                  if (title.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('أدخل عنوان المهمة')),
                    );
                    return;
                  }

                  setState(() => _uploading = true);

                  String? taskImageUrl;
                  if (_selectedImage != null) {
                    taskImageUrl = await _uploadImageToImgBB(_selectedImage!);
                    if (taskImageUrl == null) {
                      setState(() => _uploading = false);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('فشل رفع الصورة، جرّب مرة ثانية')),
                      );
                      return;
                    }
                  }

                  await _tasksRef.add({
                    'title': title,
                    'description': desc, // optional
                    'points': points,
                    'category': _selectedCategory.name, // ✅
                    'taskImageUrl': taskImageUrl,       // ✅ optional
                    'assignedChildId': widget.childId,  // ✅
                    'status': 'assigned',               // ✅
                    'createdAt': FieldValue.serverTimestamp(),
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

  Future<void> _deleteTask(String taskId) async {
    await _tasksRef.doc(taskId).delete();
  }

  void _showImageDialog(String imageUrl) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.network(imageUrl, fit: BoxFit.cover),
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

  @override
  Widget build(BuildContext context) {
    final tasksQuery = _tasksRef
        .where('assignedChildId', isEqualTo: widget.childId)
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'تسليمات بانتظار الموافقة',
            icon: const Icon(Icons.inbox),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ParentChildSubmissionsPage(
                    familyId: widget.familyId,
                    childId: widget.childId,
                    childName: widget.childName,
                  ),
                ),
              );
            },
          ),
        ],

        title: Text('مهام ${widget.childName}'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addTaskDialog,
        child: const Icon(Icons.add),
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
            return const Center(child: Text('لا يوجد مهام بعد'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final d = docs[i];
              final data = d.data();

              final title = (data['title'] ?? 'بدون عنوان').toString();
              final points = (data['points'] ?? 0);
              final status = (data['status'] ?? 'assigned').toString();

              final categoryName = (data['category'] ?? 'other').toString();
              final category = TaskCategory.values.firstWhere(
                    (c) => c.name == categoryName,
                orElse: () => TaskCategory.other,
              );

              final taskImageUrl = data['taskImageUrl'];
              final hasTaskImage = taskImageUrl is String && taskImageUrl.isNotEmpty;

              String statusLabel;
              switch (status) {
                case 'submitted':
                  statusLabel = 'بانتظار الموافقة';
                  break;
                case 'approved':
                  statusLabel = 'تمت الموافقة ✅';
                  break;
                default:
                  statusLabel = 'مُسندة للطفل';
              }

              return Card(
                child: ListTile(
                  leading: Icon(category.icon),
                  title: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text('النقاط: $points'),
                      Text(category.label),
                      if (hasTaskImage) const Text('🖼️ يوجد صورة'),
                      Text(statusLabel),
                    ],
                  ),
                  onTap: () {
                    if (hasTaskImage) {
                      _showImageDialog(taskImageUrl);
                    }
                  },
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteTask(d.id),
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
