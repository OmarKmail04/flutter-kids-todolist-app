import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/colors.dart';
import '../../../providers/session_provider.dart';

class ChildShell extends StatelessWidget {
  final String title;
  final Widget body;

  final bool showAppBar;
  final bool topSafeArea;
  final bool allowSwitchPlayer;
  final bool allowLogout;

  const ChildShell({
    super.key,
    required this.title,
    required this.body,
    this.showAppBar = true,
    this.topSafeArea = false,
    this.allowSwitchPlayer = true,
    this.allowLogout = true,
  });

  Future<void> _logoutAndReset(BuildContext context) async {
    await context.read<SessionProvider>().clearAll();
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 14,
      leading: Navigator.canPop(context) ? const BackButton() : null,
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w900,
          letterSpacing: -0.2,
        ),
      ),
      actions: [
        if (allowSwitchPlayer)
          IconButton(
            tooltip: 'Switch Player',
            icon: const Icon(Icons.switch_account_rounded),
            onPressed: () => Navigator.pushNamed(context, '/choose_child'),
          ),
        if (allowLogout)
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _logoutAndReset(context),
          ),
        const SizedBox(width: 6),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final familyId = FirebaseAuth.instance.currentUser?.uid;
    final childId = context.watch<SessionProvider>().lastChildId;

    if (familyId == null) {
      return Scaffold(
        backgroundColor: AppColors.bgTop,
        body: const Center(
          child: _KidEmptyCard(
            emoji: '🔐',
            title: 'Not logged in',
            subtitle: 'Please login to continue.',
          ),
        ),
      );
    }

    if (childId == null || childId.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.bgTop,
        appBar: showAppBar
            ? AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          titleSpacing: 14,
          title: const Text(
            'My Game',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.2),
          ),
          actions: [
            if (allowSwitchPlayer)
              IconButton(
                tooltip: 'Pick Player',
                icon: const Icon(Icons.switch_account_rounded),
                onPressed: () => Navigator.pushNamed(context, '/choose_child'),
              ),
            if (allowLogout)
              IconButton(
                tooltip: 'Logout',
                icon: const Icon(Icons.logout_rounded),
                onPressed: () => _logoutAndReset(context),
              ),
            const SizedBox(width: 6),
          ],
        )
            : null,
        body: const Padding(
          padding: EdgeInsets.all(16),
          child: Center(
            child: _KidEmptyCard(
              emoji: '🧒',
              title: 'Pick a player first',
              subtitle: 'Choose who is playing so we can start!',
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgTop,
      appBar: showAppBar ? _buildAppBar(context) : null,
      body: SafeArea(
        top: topSafeArea,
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
          child: body,
        ),
      ),
    );
  }
}

class _KidEmptyCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;

  const _KidEmptyCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.sheet,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.divider),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 28)),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
