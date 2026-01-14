import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/colors.dart';

class ChildAchievementsListPage extends StatefulWidget {
  final String childId;
  final String familyId;

  const ChildAchievementsListPage({
    super.key,
    required this.childId,
    required this.familyId,
  });

  @override
  State<ChildAchievementsListPage> createState() =>
      _ChildAchievementsListPageState();
}

class _ChildAchievementsListPageState extends State<ChildAchievementsListPage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String _selectedCategory = 'all';

  // ✅ Keys must match what's stored in Firestore: category = 'study' / 'prayer' / ...
  final List<_Category> _cats = const [
    _Category(key: 'all', label: 'All', emoji: '✨'),
    _Category(key: 'study', label: 'Study', emoji: '📚'),
    _Category(key: 'prayer', label: 'Prayer', emoji: '🕌'),
    _Category(key: 'hygiene', label: 'Hygiene', emoji: '🧼'),
    _Category(key: 'sports', label: 'Sports', emoji: '⚽'),
    _Category(key: 'art', label: 'Art', emoji: '🎨'),
    _Category(key: 'behavior', label: 'Behavior', emoji: '🌟'),
    _Category(key: 'other', label: 'Other', emoji: '📌'),
  ];

  _Category _catByKey(String key) {
    return _cats.firstWhere(
          (c) => c.key == key,
      orElse: () => _cats.last,
    );
  }

  Color _tintForCategory(String key) {
    switch (key) {
      case 'study':
        return AppColors.primary;
      case 'prayer':
        return const Color(0xFF2E7D32);
      case 'hygiene':
        return const Color(0xFFFF8A00);
      case 'sports':
        return const Color(0xFFE53935);
      case 'art':
        return const Color(0xFF7C5CFF);
      case 'behavior':
        return AppColors.accent;
      case 'other':
        return AppColors.textMuted;
      default:
        return AppColors.textMuted; // all
    }
  }

  Query<Map<String, dynamic>> _query() {
    final base = _db
        .collection('families')
        .doc(widget.familyId)
        .collection('achievements')
        .where('childId', isEqualTo: widget.childId);

    if (_selectedCategory == 'all') {
      return base.orderBy('createdAt', descending: true);
    }

    return base
        .where('category', isEqualTo: _selectedCategory)
        .orderBy('createdAt', descending: true);
  }

  void _showImageDialog(String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(18),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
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
      backgroundColor: AppColors.bgTop,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: const BackButton(color: AppColors.textDark),
        centerTitle: true,
        title: const Text(
          'My Achievements ⭐',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.2),
        ),
        actions: const [SizedBox(width: 6)],
      ),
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
          child: Column(
            children: [
              const SizedBox(height: 12),

              // ✅ category pills (Emoji + Label فقط)
              SizedBox(
                height: 54,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemCount: _cats.length,
                  itemBuilder: (context, i) {
                    final c = _cats[i];
                    final selected = _selectedCategory == c.key;

                    return _CategoryPill(
                      emoji: c.emoji,
                      label: c.label,
                      tint: _tintForCategory(c.key),
                      selected: selected,
                      onTap: () => setState(() => _selectedCategory = c.key),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _query().snapshots(),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snap.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: _EmptyAchievementsCard(),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data();

                        final title = (data['title'] ?? 'Untitled').toString();
                        final categoryKey =
                        (data['category'] ?? 'other').toString();
                        final cat = _catByKey(categoryKey);

                        final completed = (data['completed'] ?? false) == true;
                        final points = (data['points'] is num)
                            ? (data['points'] as num).toInt()
                            : 0;

                        final imageUrl = data['imageUrl'];
                        final hasImage = imageUrl is String &&
                            imageUrl.trim().isNotEmpty;

                        return _AchievementCard(
                          emoji: cat.emoji,
                          tint: _tintForCategory(categoryKey),
                          title: title,
                          categoryLabel: cat.label,
                          points: points,
                          completed: completed,
                          imageUrl: hasImage ? imageUrl : null,
                          onTapImage:
                          hasImage ? () => _showImageDialog(imageUrl) : null,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ============================== MODELS ============================== */

class _Category {
  final String key;
  final String label;
  final String emoji;

  const _Category({
    required this.key,
    required this.label,
    required this.emoji,
  });
}

/* ============================== UI ============================== */

class _CategoryPill extends StatelessWidget {
  final String emoji;
  final String label;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.emoji,
    required this.label,
    required this.tint,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? tint.withOpacity(0.14) : AppColors.sheet,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? tint.withOpacity(0.35) : AppColors.divider,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: AppColors.textDark,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  final String emoji;
  final Color tint;

  final String title;
  final String categoryLabel;
  final int points;
  final bool completed;

  final String? imageUrl;
  final VoidCallback? onTapImage;

  const _AchievementCard({
    required this.emoji,
    required this.tint,
    required this.title,
    required this.categoryLabel,
    required this.points,
    required this.completed,
    required this.imageUrl,
    required this.onTapImage,
  });

  @override
  Widget build(BuildContext context) {
    final statusText = completed ? 'Completed' : 'In progress';
    final statusIcon =
    completed ? Icons.check_circle_rounded : Icons.pending_rounded;
    final statusTint = completed ? AppColors.success : AppColors.warning;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: tint.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Center(
                    child: Text(emoji, style: const TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color:
                          completed ? AppColors.textMuted : AppColors.textDark,
                          fontSize: 15.5,
                          decoration:
                          completed ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _MiniChip(
                            icon: Icons.category_rounded,
                            text: categoryLabel,
                          ),
                          _MiniChip(
                            icon: Icons.star_rounded,
                            text: '$points stars',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: statusTint.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 16, color: statusTint),
                      const SizedBox(width: 6),
                      Text(
                        statusText,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          color: statusTint,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (imageUrl != null) ...[
              const SizedBox(height: 12),
              InkWell(
                onTap: onTapImage,
                borderRadius: BorderRadius.circular(18),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    children: [
                      SizedBox(
                        height: 160,
                        width: double.infinity,
                        child: Image.network(
                          imageUrl!,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.45),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.photo_rounded,
                                  color: Colors.white, size: 16),
                              SizedBox(width: 6),
                              Text(
                                'Tap to view',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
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
              fontWeight: FontWeight.w900,
              fontSize: 12,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAchievementsCard extends StatelessWidget {
  const _EmptyAchievementsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: double.infinity,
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
                color: AppColors.accent.withOpacity(0.14),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.divider),
              ),
              child: const Center(
                child: Text('🏆', style: TextStyle(fontSize: 28)),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'No achievements yet…',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Complete missions to unlock achievements ✨',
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
