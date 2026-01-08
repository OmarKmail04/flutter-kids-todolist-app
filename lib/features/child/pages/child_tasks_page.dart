import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';

import '../../../providers/session_provider.dart';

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

class ChildTasksPage extends StatefulWidget {
  const ChildTasksPage({super.key});

  @override
  State<ChildTasksPage> createState() => _ChildTasksPageState();
}

class _ChildTasksPageState extends State<ChildTasksPage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  bool _uploading = false;
  String? _uploadingTaskId; // عشان ما يعطّل كل الأزرار

  String get _familyId => FirebaseAuth.instance.currentUser!.uid;

  String? get _childId => context.read<SessionProvider>().lastChildId;

  CollectionReference<Map<String, dynamic>> get _tasksRef => _db
      .collection('families')
      .doc(_familyId)
      .collection('tasks');

  CollectionReference<Map<String, dynamic>> get _submissionsRef => _db
      .collection('families')
      .doc(_familyId)
      .collection('submissions');

  Future<String?> _uploadImageToImgBB(File file) async {
    try {
      final url = Uri.parse('https://api.imgbb.com/1/upload');
      final request = http.MultipartRequest('POST', url);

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

  Future<void> _submitTaskProof(String taskId) async {
    final childId = _childId;
    if (childId == null) return;

    // 👇 اسأل الطفل أولاً
    final choice = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تسليم المهمة'),
        content: const Text('هل تريد رفع صورة كإثبات؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('بدون صورة'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('رفع صورة'),
          ),
        ],
      ),
    );

    // لو سكّر الحوار
    if (choice == null) return;

    File? proofFile;

    // إذا اختار يرفع صورة
    if (choice == true) {
      final xfile = await _picker.pickImage(source: ImageSource.gallery);
      if (xfile == null) return; // تراجع
      proofFile = File(xfile.path);
    }

    setState(() {
      _uploading = true;
      _uploadingTaskId = taskId;
    });

    try {
      String? proofUrl;

      // ارفع الصورة فقط إذا موجودة
      if (proofFile != null) {
        proofUrl = await _uploadImageToImgBB(proofFile);
        if (proofUrl == null) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('فشل رفع الصورة')),
          );
          return;
        }
      }

      final now = Timestamp.now();

      await _db.runTransaction((tx) async {
        final taskRef = _tasksRef.doc(taskId);
        final taskSnap = await tx.get(taskRef);
        if (!taskSnap.exists) return;

        final task = taskSnap.data() as Map<String, dynamic>;
        final status = (task['status'] ?? 'assigned').toString();

        if (status != 'assigned') return;

        final submissionRef = _submissionsRef.doc();

        tx.set(submissionRef, {
          'taskId': taskId,
          'childId': childId,
          'imageUrl': proofUrl, // 👈 ممكن null
          'status': 'submitted',
          'submittedAt': now,
          'reviewedAt': null,
        });

        tx.update(taskRef, {
          'status': 'submitted',
          'submittedAt': now,
        });
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تسليم المهمة بنجاح ✅')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
          _uploadingTaskId = null;
        });
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final childId = context.watch<SessionProvider>().lastChildId;

    if (childId == null) {
      return const Scaffold(
        body: Center(child: Text('اختاري طفل أولاً')),
      );
    }

    final tasksQuery = _tasksRef
        .where('assignedChildId', isEqualTo: childId)
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('مهامي'),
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
            return const Center(child: Text('لا يوجد مهام مسندة لك'));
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
              Widget trailing;

              if (status == 'assigned') {
                statusLabel = 'مطلوب إثبات';
                final isThisUploading = _uploading && _uploadingTaskId == d.id;
                trailing = ElevatedButton(
                  onPressed: (_uploading && !isThisUploading)
                      ? null
                      : () => _submitTaskProof(d.id),
                  child: isThisUploading
                      ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Text('تسليم'),
                );
              } else if (status == 'submitted') {
                statusLabel = 'بانتظار الموافقة';
                trailing = const Text('⏳');
              } else {
                statusLabel = 'تمت الموافقة ✅';
                trailing = const Text('✅');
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
                      if (hasTaskImage) const Text('🖼️ يوجد صورة وصف'),
                      Text(statusLabel),
                    ],
                  ),
                  onTap: () {
                    if (hasTaskImage) _showImageDialog(taskImageUrl);
                  },
                  trailing: trailing,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
