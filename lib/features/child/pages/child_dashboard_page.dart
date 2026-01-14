import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';

import '../../../providers/session_provider.dart';
import '../../../core/constants/colors.dart';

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

    if (familyId == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }

    // If no child selected (shouldn't happen usually)
    if (childId == null || childId.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.bgTop,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          title: const Text(
            'My Game',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.2),
          ),
          actions: [
            IconButton(
              tooltip: 'Logout',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => _logoutAndReset(context),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: const Center(child: Text('Pick a child first')),
      );
    }

    final db = FirebaseFirestore.instance;

    final childDocRef =
    db.collection('families').doc(familyId).collection('children').doc(childId);

    final tasksQuery = db
        .collection('families')
        .doc(familyId)
        .collection('tasks')
        .where('assignedChildId', isEqualTo: childId);

    final siblingsQuery = db
        .collection('families')
        .doc(familyId)
        .collection('children')
        .orderBy('points', descending: true)
        .limit(3);

    return Scaffold(
      backgroundColor: AppColors.bgTop,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 14,
        title: const Text(
          'My Game',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.2),
        ),

        // ✅ removed Switch Player button (as requested)
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _logoutAndReset(context),
          ),
          const SizedBox(width: 6),
        ],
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
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: childDocRef.snapshots(),
            builder: (context, childSnap) {
              if (childSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (childSnap.hasError) {
                return Center(child: Text('Error: ${childSnap.error}'));
              }

              final childData = childSnap.data?.data() ?? {};
              final childName = (childData['name'] ?? 'Player').toString();

              final points = childData['points'];
              final pointsInt = (points is num) ? points.toInt() : 0;

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: tasksQuery.snapshots(),
                builder: (context, taskSnap) {
                  if (taskSnap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (taskSnap.hasError) {
                    return const Center(child: Text('Error: Something went wrong'));
                  }

                  final all = taskSnap.data?.docs ?? [];

                  // local sort by createdAt if exists
                  all.sort((a, b) {
                    final ta = a.data()['createdAt'];
                    final tb = b.data()['createdAt'];
                    final am = (ta is Timestamp) ? ta.millisecondsSinceEpoch : 0;
                    final bm = (tb is Timestamp) ? tb.millisecondsSinceEpoch : 0;
                    return bm.compareTo(am);
                  });

                  final total = all.length;
                  final approved =
                      all.where((d) => (d.data()['status'] ?? '') == 'approved').length;
                  final xpRatio = total == 0 ? 0.0 : (approved / total).clamp(0.0, 1.0);

                  // pick a “today mission”
                  QueryDocumentSnapshot<Map<String, dynamic>>? missionDoc;
                  for (final d in all) {
                    final st = (d.data()['status'] ?? '').toString();
                    if (st == 'assigned' || st == 'submitted') {
                      missionDoc = d;
                      break;
                    }
                  }
                  missionDoc ??= all.isNotEmpty ? all.first : null;

                  final mission = missionDoc?.data();
                  final missionTitle = (mission?['title'] ?? 'No mission yet').toString();
                  final missionPoints = mission?['points'];
                  final missionStatus = (mission?['status'] ?? '').toString();
                  final hasMission = missionDoc != null && all.isNotEmpty;

                  // level = points / 100
                  final level = (pointsInt ~/ 100) + 1;

                  // mood
                  final mood = tigerMoodFromXp(xpRatio);

                  return ScrollConfiguration(
                    behavior: const _NoGlowScroll(),
                    child: CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                            child: _GameHeroCard(
                              childName: childName,
                              level: level,
                              points: pointsInt,
                              xpRatio: xpRatio,
                              mood: mood,
                              missionTitle: hasMission ? missionTitle : 'No missions yet…',
                              missionSubtitle: hasMission
                                  ? _subtitleForStatus(missionStatus, missionPoints)
                                  : 'Ask your parent to add a mission for you 😄',
                              onStart: hasMission
                                  ? () => Navigator.pushNamed(context, '/child_tasks')
                                  : null,

                              // ✅ extra tap: tap mission card opens tasks too
                              onTapMissionCard: hasMission
                                  ? () => Navigator.pushNamed(context, '/child_tasks')
                                  : null,
                            ),
                          ),
                        ),

                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                            child: _ProgressStrip(
                              approved: approved,
                              total: total,
                              xpRatio: xpRatio,
                              points: pointsInt,
                            ),
                          ),
                        ),

                        // sibling league
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: Row(
                              children: const [
                                Text(
                                  'Sibling League',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textDark,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text('🏁', style: TextStyle(fontSize: 16)),
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                              stream: siblingsQuery.snapshots(),
                              builder: (context, sibSnap) {
                                if (sibSnap.connectionState == ConnectionState.waiting) {
                                  return const _SkeletonLeague();
                                }
                                final docs = sibSnap.data?.docs ?? [];
                                return _SiblingLeague(
                                  docs: docs,
                                  currentChildId: childId,
                                );
                              },
                            ),
                          ),
                        ),

                        // menu title
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Game Menu',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textDark,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Choose what to play next',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // grid menu
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          sliver: SliverGrid(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 1.12,
                            ),
                            delegate: SliverChildListDelegate(
                              [
                                _ActionTile(
                                  emoji: '🧩',
                                  title: 'Missions',
                                  subtitle: 'Your tasks & quests',
                                  cornerIcon: Icons.checklist_rounded,
                                  onTap: () => Navigator.pushNamed(context, '/child_tasks'),
                                ),
                                _ActionTile(
                                  emoji: '🏆',
                                  title: 'Wins',
                                  subtitle: 'Completed missions',
                                  cornerIcon: Icons.emoji_events_rounded,
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    '/child_completed_tasks',
                                  ),
                                ),
                                _ActionTile(
                                  emoji: '🎁',
                                  title: 'Rewards',
                                  subtitle: 'Unlocked gifts',
                                  cornerIcon: Icons.card_giftcard_rounded,
                                  onTap: () => Navigator.pushNamed(context, '/child_rewards'),
                                ),
                                _ActionTile(
                                  emoji: '⭐',
                                  title: 'Achievements',
                                  subtitle: 'Badges & progress',
                                  cornerIcon: Icons.verified_rounded,
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    '/child_achievements',
                                    arguments: {
                                      'familyId': familyId,
                                      'childId': childId,
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // empty state
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: all.isEmpty ? const _FunEmptyCard() : const SizedBox.shrink(),
                          ),
                        ),

                        const SliverToBoxAdapter(child: SizedBox(height: 90)),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  static String _subtitleForStatus(String status, dynamic points) {
    final p = (points is num) ? points.toInt() : 0;
    if (status == 'approved') return 'Completed! You earned $p stars ⭐';
    if (status == 'submitted') return 'Submitted! Waiting for approval ⏳';
    return 'Finish it to earn $p stars ⭐';
  }
}

/* ------------------------------ SCROLL ------------------------------ */

class _NoGlowScroll extends ScrollBehavior {
  const _NoGlowScroll();

  @override
  Widget buildOverscrollIndicator(
      BuildContext context,
      Widget child,
      ScrollableDetails details,
      ) {
    return child;
  }
}

/* ------------------------------ MOOD LOGIC ------------------------------ */

enum _TigerMood { sleepy, happy, excited }

_TigerMood tigerMoodFromXp(double xp) {
  if (xp <= 0.0) return _TigerMood.sleepy;
  if (xp < 0.60) return _TigerMood.happy;
  return _TigerMood.excited;
}

extension TigerMoodX on _TigerMood {
  String get bubble {
    switch (this) {
      case _TigerMood.sleepy:
        return "No XP yet… let's start! 😴";
      case _TigerMood.happy:
        return "Nice! Keep going 🙂";
      case _TigerMood.excited:
        return "WOW! You're on fire! 🤩";
    }
  }

  String get badge {
    switch (this) {
      case _TigerMood.sleepy:
        return "WARM UP";
      case _TigerMood.happy:
        return "LEVELING UP";
      case _TigerMood.excited:
        return "SUPER MODE";
    }
  }
}

/* ------------------------------ HERO CARD (UPDATED UI) ------------------------------ */

class _GameHeroCard extends StatelessWidget {
  final String childName;
  final int level;
  final int points;
  final double xpRatio;
  final _TigerMood mood;

  final String missionTitle;
  final String missionSubtitle;
  final VoidCallback? onStart;

  final VoidCallback? onTapMissionCard;

  const _GameHeroCard({
    required this.childName,
    required this.level,
    required this.points,
    required this.xpRatio,
    required this.mood,
    required this.missionTitle,
    required this.missionSubtitle,
    required this.onStart,
    required this.onTapMissionCard,
  });

  @override
  Widget build(BuildContext context) {
    final xpPct = (xpRatio * 100).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFFE8D6).withOpacity(0.85),
            const Color(0xFFFFF2E6).withOpacity(0.95),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          // top row: greeting + tiger
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hey $childName 👋',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textDark,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ready for your quest?',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // badges row (more playful)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Pill(
                            text: 'LEVEL $level',
                            icon: Icons.auto_awesome_rounded,
                            tint: AppColors.primary,
                          ),
                          _Pill(
                            text: mood.badge,
                            icon: Icons.bolt_rounded,
                            tint: AppColors.accent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // tiger + bubble (tap ripple to feel interactive)
              _TigerWithBubble(
                bubbleText: mood.bubble,
                pulse: mood == _TigerMood.excited,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // mission card (tap-able)
          InkWell(
            onTap: onTapMissionCard,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.sheet.withOpacity(0.92),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _XpRing(value: xpRatio, labelTop: 'XP', labelBottom: '$xpPct%'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Today's Mission",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          missionTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textDark,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          missionSubtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMuted,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // start button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: onStart,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text(
                              'START',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.surface,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),
                        _MiniRewardHint(points: points),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TigerWithBubble extends StatefulWidget {
  final String bubbleText;
  final bool pulse;
  const _TigerWithBubble({required this.bubbleText, required this.pulse});

  @override
  State<_TigerWithBubble> createState() => _TigerWithBubbleState();
}

class _TigerWithBubbleState extends State<_TigerWithBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _s;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _s = Tween<double>(begin: 1.0, end: 1.06)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));

    if (widget.pulse) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _TigerWithBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulse && !oldWidget.pulse) {
      _c.repeat(reverse: true);
    } else if (!widget.pulse && oldWidget.pulse) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 122,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _SpeechBubble(text: widget.bubbleText),
          const SizedBox(height: 6),
          ScaleTransition(
            scale: _s,
            child: SizedBox(
              height: 92,
              width: 92,
              child: Lottie.asset(
                'assets/animations/CuteTiger.json',
                repeat: true,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeechBubble extends StatelessWidget {
  final String text;
  const _SpeechBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.sheet,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Text(
        text,
        textAlign: TextAlign.right,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: AppColors.textDark,
          fontSize: 11.5,
          height: 1.1,
        ),
      ),
    );
  }
}

class _XpRing extends StatelessWidget {
  final double value;
  final String labelTop;
  final String labelBottom;

  const _XpRing({
    required this.value,
    required this.labelTop,
    required this.labelBottom,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 74,
      height: 74,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.divider),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 74,
            height: 74,
            child: CircularProgressIndicator(
              value: value,
              strokeWidth: 8,
              backgroundColor: AppColors.fieldBorder,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                labelTop,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.textMuted,
                  fontSize: 10,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                labelBottom,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark,
                  fontSize: 14,
                  height: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniRewardHint extends StatelessWidget {
  final int points;
  const _MiniRewardHint({required this.points});

  @override
  Widget build(BuildContext context) {
    final next = ((points ~/ 100) + 1) * 100;
    final remain = (next - points).clamp(0, 999999);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          const Text('🎁', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              remain == 0
                  ? 'Reward ready! Check Rewards ✨'
                  : '$remain points to the next level reward ✨',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: AppColors.textDark,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* ------------------------------ PROGRESS STRIP (MORE FUN) ------------------------------ */

class _ProgressStrip extends StatelessWidget {
  final int approved;
  final int total;
  final double xpRatio;
  final int points;

  const _ProgressStrip({
    required this.approved,
    required this.total,
    required this.xpRatio,
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (xpRatio * 100).round();
    final text = total == 0 ? 'No missions yet' : '$approved / $total missions completed';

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
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: const Center(child: Text('🚀', style: TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Progress',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.textDark.withOpacity(0.95),
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: xpRatio,
                    minHeight: 10,
                    backgroundColor: AppColors.fieldBorder,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        text,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Text(
                        '$pct% XP',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppColors.textDark,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}

/* ------------------------------ SIBLING LEAGUE ------------------------------ */

class _SiblingLeague extends StatelessWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
  final String currentChildId;

  const _SiblingLeague({
    required this.docs,
    required this.currentChildId,
  });

  @override
  Widget build(BuildContext context) {
    if (docs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.sheet,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.divider),
        ),
        child: const Text(
          'No players yet. Add kids from the parent account 🙂',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textMuted),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.sheet,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: List.generate(docs.length, (i) {
          final d = docs[i];
          final data = d.data();
          final name = (data['name'] ?? 'Player').toString();
          final pts = data['points'];
          final ptsInt = (pts is num) ? pts.toInt() : 0;
          final isMe = d.id == currentChildId;

          final medal = i == 0 ? '🥇' : i == 1 ? '🥈' : '🥉';

          return Padding(
            padding: EdgeInsets.only(bottom: i == docs.length - 1 ? 0 : 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe ? AppColors.accent.withOpacity(0.10) : AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  Text(medal, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isMe ? '$name (You)' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Text(
                      '$ptsInt ⭐',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.textDark,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _SkeletonLeague extends StatelessWidget {
  const _SkeletonLeague();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.sheet,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: List.generate(3, (i) {
          return Padding(
            padding: EdgeInsets.only(bottom: i == 2 ? 0 : 10),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.divider),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/* ------------------------------ ACTION TILE ------------------------------ */

class _ActionTile extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final IconData cornerIcon;
  final VoidCallback onTap;

  const _ActionTile({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.cornerIcon,
    required this.onTap,
  });

  Color _tintForTitle() {
    final t = title.toLowerCase();
    if (t.contains('mission')) return AppColors.primary;
    if (t.contains('win')) return AppColors.accent;
    if (t.contains('reward')) return const Color(0xFFFFC857);
    return const Color(0xFF7C5CFF);
  }

  @override
  Widget build(BuildContext context) {
    final tint = _tintForTitle();

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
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
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tint.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 18)),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: Icon(cornerIcon, color: tint.withOpacity(0.55)),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 58),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMuted,
                      fontSize: 12,
                      height: 1.15,
                    ),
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

/* ------------------------------ EMPTY ------------------------------ */

class _FunEmptyCard extends StatelessWidget {
  const _FunEmptyCard();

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
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.divider),
            ),
            child: const Center(child: Text('🛰️', style: TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No missions yet…',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.textDark,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Ready when you are! Ask your parent to add a mission for you 😄',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ------------------------------ PILL ------------------------------ */

class _Pill extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color tint;

  const _Pill({
    required this.text,
    required this.icon,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () {}, // tiny "feel" interaction
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: tint.withOpacity(0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: tint.withOpacity(0.9)),
            const SizedBox(width: 8),
            Text(
              text,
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
