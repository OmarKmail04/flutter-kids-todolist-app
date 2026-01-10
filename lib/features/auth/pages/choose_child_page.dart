import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/session_provider.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/sizes.dart';
import '../../shared/widgets/app_gradient_bg.dart';
import '../widgets/auth_header.dart';
import '../widgets/child_player_tile.dart';

class ChooseChildPage extends StatelessWidget {
  const ChooseChildPage({super.key});

  Future<void> _logoutAndReset(BuildContext context) async {
    await context.read<SessionProvider>().clearAll();
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final headerKey = GlobalKey<AuthHeaderState>();


    if (uid == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final childrenRef = FirebaseFirestore.instance
        .collection('families')
        .doc(uid)
        .collection('children')
        .orderBy('name');

    const headerH = 185.0;

    return Scaffold(
      body: AppGradientBg(
        child: SafeArea(
          child: Stack(
            children: [
              // ===== Header =====
              Positioned(
                left: AppSizes.side,
                right: AppSizes.side,
                top: AppSizes.top,
                height: headerH,
                child: AuthHeader(key: headerKey),

              ),

              // ===== Sheet =====
              Positioned(
                left: AppSizes.side,
                right: AppSizes.side,
                top: headerH - 18,
                bottom: 12,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.sheet.withOpacity(0.96),
                    borderRadius: BorderRadius.circular(AppSizes.sheetRadius),
                    border: Border.all(color: Colors.white.withOpacity(0.85)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.10),
                        blurRadius: 36,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                    child: Column(
                      children: [
                        // handle
                        Container(
                          width: AppSizes.handleW,
                          height: AppSizes.handleH,
                          decoration: BoxDecoration(
                            color: AppColors.handle,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // title row + switch
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Choose your player ✨",
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Tap a card to start ✨",
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                      color: AppColors.textSoft,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () => _logoutAndReset(context),
                              borderRadius: BorderRadius.circular(99),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(99),
                                  border:
                                  Border.all(color: AppColors.fieldBorder),
                                ),
                                child: const Icon(
                                  Icons.swap_horiz_rounded,
                                  color: AppColors.coral,
                                  size: 20,
                                ),
                              ),
                            )
                          ],
                        ),

                        const SizedBox(height: 16),

                        // ===== Players list =====
                        Expanded(
                          child: StreamBuilder<QuerySnapshot>(
                            stream: childrenRef.snapshots(),
                            builder: (context, snapshot) {
                              // ✅ Loading state (مرتب)
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircularProgressIndicator(),
                                      SizedBox(height: 10),
                                      Text("Loading players..."),
                                    ],
                                  ),
                                );
                              }

                              if (snapshot.hasError) {
                                return Center(
                                  child: Text(
                                    "Error: ${snapshot.error}",
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.errorText,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                );
                              }

                              final docs = snapshot.data?.docs ?? [];

                              // ✅ Empty state (Card لطيف)
                              if (docs.isEmpty) {
                                return Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                          color: AppColors.fieldBorder),
                                    ),
                                    child: const Text(
                                      "No players yet 👶\nAsk your parent to add a child.",
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                );
                              }

                              return ListView.separated(
                                padding:
                                const EdgeInsets.only(top: 6, bottom: 6),
                                physics: const BouncingScrollPhysics(),
                                itemCount: docs.length,
                                separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                                itemBuilder: (context, i) {
                                  final d = docs[i];
                                  final data =
                                  d.data() as Map<String, dynamic>;
                                  final name =
                                  (data['name'] ?? 'Child').toString();

                                  return ChildPlayerTile(
                                    name: name,
                                    onTap: () async {
                                      await headerKey.currentState?.playTap();

                                      await context.read<SessionProvider>().setLastChildId(d.id);
                                      if (!context.mounted) return;
                                      Navigator.pushReplacementNamed(context, '/child_pin');
                                    },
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
