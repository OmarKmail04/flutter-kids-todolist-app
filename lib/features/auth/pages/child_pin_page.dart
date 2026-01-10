import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';

import '../../../providers/session_provider.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/sizes.dart';
import '../../shared/widgets/app_gradient_bg.dart';

class ChildPinPage extends StatefulWidget {
  const ChildPinPage({super.key});

  @override
  State<ChildPinPage> createState() => _ChildPinPageState();
}

class _ChildPinPageState extends State<ChildPinPage> with TickerProviderStateMixin {
  static const int _pinLen = 4;

  String childName = "Child";
  String pin = "";
  String error = "";
  bool loading = false;

  // Tiger reacts
  bool _tigerActive = false;
  bool _shake = false;

  // Small success sparkle
  bool _success = false;

  // Animations
  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final doc = await _getChildDoc();
      final data = doc?.data();
      if (!mounted) return;
      setState(() => childName = (data?['name'] ?? 'Child').toString());
    });
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  Future<void> _logoutAndReset() async {
    await context.read<SessionProvider>().clearAll();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  Future<DocumentSnapshot<Map<String, dynamic>>?> _getChildDoc() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final childId = context.read<SessionProvider>().lastChildId;
    if (uid == null || childId == null) return null;

    return FirebaseFirestore.instance
        .collection('families')
        .doc(uid)
        .collection('children')
        .doc(childId)
        .get();
  }

  void _setTigerActive() {
    if (_tigerActive) return;
    setState(() => _tigerActive = true);

    // يرجع هادي بعد شوي
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      if (pin.isNotEmpty) return; // إذا لسه في إدخال خلّيه active
      setState(() => _tigerActive = false);
    });
  }

  void _addDigit(String d) {
    if (loading) return;
    if (pin.length >= _pinLen) return;

    HapticFeedback.selectionClick(); // ✅ (1) haptic
    _setTigerActive();

    setState(() {
      error = "";
      pin += d;
    });
  }

  void _backspace() {
    if (loading) return;
    if (pin.isEmpty) return;

    HapticFeedback.selectionClick();
    _setTigerActive();

    setState(() {
      error = "";
      pin = pin.substring(0, pin.length - 1);
      if (pin.isEmpty) _tigerActive = false;
    });
  }

  void _clearPin() {
    if (loading) return;

    HapticFeedback.selectionClick();

    setState(() {
      error = "";
      pin = "";
      _tigerActive = false;
    });
  }

  Future<void> _wrongPinReaction() async {
    if (!mounted) return;

    setState(() {
      _shake = true;
    });
    _shakeCtrl.forward(from: 0);

    HapticFeedback.mediumImpact();

    await Future.delayed(const Duration(milliseconds: 520));
    if (!mounted) return;
    setState(() => _shake = false);
  }

  Future<void> _checkPin() async {
    if (loading) return;

    setState(() {
      error = "";
      loading = true;
    });

    try {
      final doc = await _getChildDoc();
      if (doc == null || !doc.exists) {
        setState(() {
          error = "Child not found. Please pick again.";
          loading = false;
        });
        return;
      }

      final data = doc.data()!;
      final storedPin = (data['pin'] ?? data['pinHash'] ?? '').toString();

      if (pin.length < _pinLen) {
        setState(() {
          error = "Enter $_pinLen digits";
          loading = false;
        });
        return;
      }

      if (pin != storedPin) {
        setState(() {
          error = "Wrong PIN 😅";
          pin = "";
          _tigerActive = false;
          loading = false;
        });
        await _wrongPinReaction(); // ✅ (4) shake + feedback
        return;
      }

      // ✅ success moment
      if (!mounted) return;
      setState(() {
        loading = false;
        _success = true;
      });

      HapticFeedback.heavyImpact();

      await Future.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/child');
    } catch (e) {
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    if (session.lastChildId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Navigator.pushReplacementNamed(context, '/choose_child');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: AppGradientBg(
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: AppSizes.side,
              right: AppSizes.side,
              top: AppSizes.top,
              bottom: 12,
            ),
            child: Column(
              children: [
                // Top bar
                Row(
                  children: [
                    _SoftIconBtn(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: loading
                          ? null
                          : () async {
                        await context.read<SessionProvider>().clearChild();
                        if (!context.mounted) return;
                        Navigator.pushReplacementNamed(context, '/choose_child');
                      },
                    ),
                    const Spacer(),
                    _SoftIconBtn(
                      icon: Icons.logout_rounded,
                      iconColor: AppColors.coral,
                      onTap: loading ? null : _logoutAndReset,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Expanded(
                  child: Stack(
                    children: [
                      // Main card
                      AnimatedBuilder(
                        animation: _shakeCtrl,
                        builder: (context, child) {
                          // Shake offset
                          final t = _shakeCtrl.value;
                          final dx = _shake
                              ? (math.sin(t * math.pi * 10) * 10.0) * (1 - t)
                              : 0.0;
                          return Transform.translate(offset: Offset(dx, 0), child: child);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.sheet.withOpacity(0.96),
                            borderRadius: BorderRadius.circular(AppSizes.sheetRadius),
                            border: Border.all(color: Colors.white.withOpacity(0.85)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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

                                // header strip (هادئ + تفاعل)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOut,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _shake
                                        ? AppColors.coral.withOpacity(0.14)
                                        : AppColors.yellow.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: Colors.white.withOpacity(0.9)),
                                  ),
                                  child: Row(
                                    children: [
                                      // Tiger
                                      AnimatedContainer(
                                        duration: const Duration(milliseconds: 220),
                                        curve: Curves.easeOut,
                                        width: 54,
                                        height: 54,
                                        transform: Matrix4.translationValues(
                                          _tigerActive ? 0 : 0,
                                          _tigerActive ? -2 : 0,
                                          0,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: AppColors.fieldBorder),
                                          boxShadow: _tigerActive
                                              ? [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.06),
                                              blurRadius: 18,
                                              offset: const Offset(0, 10),
                                            )
                                          ]
                                              : [],
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(16),
                                          child: Opacity(
                                            opacity: _tigerActive ? 1.0 : 0.80,
                                            child: Lottie.asset(
                                              "assets/animations/CuteTiger.json",
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => const Icon(
                                                Icons.pets_rounded,
                                                color: AppColors.yellow,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "Hi $childName 👋",
                                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                                fontWeight: FontWeight.w900,
                                                color: AppColors.textDark,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              "Enter your PIN to play ✨",
                                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.textSoft,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 12),

                                // ✅ (3) dots + progress
                                _PinDotsWithProgress(
                                  length: _pinLen,
                                  filled: pin.length,
                                  hasError: error.isNotEmpty,
                                ),

                                if (error.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    error,
                                    style: const TextStyle(
                                      color: AppColors.errorText,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],

                                const SizedBox(height: 12),

                                // Keypad
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (context, c) {
                                      const gap = 12.0;

                                      // أحجام مريحة ومتناسقة
                                      final keyH = (c.maxHeight - gap * 3) / 4.25;

                                      Widget row(List<Widget> kids) => Row(
                                        children: [
                                          Expanded(child: kids[0]),
                                          const SizedBox(width: gap),
                                          Expanded(child: kids[1]),
                                          const SizedBox(width: gap),
                                          Expanded(child: kids[2]),
                                        ],
                                      );

                                      Widget numKey(String n) => _KeyTile(
                                        h: keyH,
                                        label: n,
                                        disabled: loading,
                                        onTap: () => _addDigit(n),
                                      );

                                      Widget iconKey(IconData icon, VoidCallback cb, {Color? color}) =>
                                          _KeyTile(
                                            h: keyH,
                                            icon: icon,
                                            iconColor: color,
                                            disabled: loading,
                                            onTap: cb,
                                          );

                                      return Column(
                                        children: [
                                          row([numKey("1"), numKey("2"), numKey("3")]),
                                          const SizedBox(height: gap),
                                          row([numKey("4"), numKey("5"), numKey("6")]),
                                          const SizedBox(height: gap),
                                          row([numKey("7"), numKey("8"), numKey("9")]),
                                          const SizedBox(height: gap),
                                          row([
                                            iconKey(Icons.refresh_rounded, _clearPin,
                                                color: AppColors.textSoft),
                                            numKey("0"),
                                            iconKey(Icons.backspace_outlined, _backspace),
                                          ]),
                                        ],
                                      );
                                    },
                                  ),
                                ),

                                const SizedBox(height: 12),

                                // Submit
                                SizedBox(
                                  height: 54,
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: (loading || pin.length != _pinLen) ? null : _checkPin,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.coral,
                                      disabledBackgroundColor: AppColors.coral.withOpacity(0.45),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                    ),
                                    child: loading
                                        ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.4,
                                        color: Colors.white,
                                      ),
                                    )
                                        : const Text(
                                      "Let’s go!",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // ✅ small “success sparkles” overlay (خفيف جدًا)
                      IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: _success ? 1 : 0,
                          duration: const Duration(milliseconds: 180),
                          child: Stack(
                            children: const [
                              _Sparkle(top: 180, left: 42, size: 18),
                              _Sparkle(top: 210, right: 56, size: 14),
                              _Sparkle(top: 240, left: 88, size: 12),
                              _Sparkle(top: 220, right: 120, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SoftIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color? iconColor;

  const _SoftIconBtn({
    required this.icon,
    this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.fieldBorder),
        ),
        child: Icon(icon, size: 18, color: iconColor ?? AppColors.textDark),
      ),
    );
  }
}

class _PinDotsWithProgress extends StatelessWidget {
  final int length;
  final int filled;
  final bool hasError;

  const _PinDotsWithProgress({
    required this.length,
    required this.filled,
    required this.hasError,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (filled / length).clamp(0.0, 1.0);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(length, (i) {
            final active = i < filled;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? AppColors.yellow : Colors.white,
                border: Border.all(
                  color: hasError ? AppColors.errorText : AppColors.fieldBorder,
                  width: 1.2,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 8,
            width: 150,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              border: Border.all(
                color: hasError ? AppColors.errorText : AppColors.fieldBorder,
              ),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                height: 8,
                width: 150 * progress,
                decoration: BoxDecoration(
                  color: hasError ? AppColors.errorText.withOpacity(0.75) : AppColors.yellow,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _KeyTile extends StatefulWidget {
  final double h;
  final String? label;
  final IconData? icon;
  final Color? iconColor;
  final VoidCallback onTap;
  final bool disabled;

  const _KeyTile({
    required this.h,
    required this.onTap,
    required this.disabled,
    this.label,
    this.icon,
    this.iconColor,
  });

  @override
  State<_KeyTile> createState() => _KeyTileState();
}

class _KeyTileState extends State<_KeyTile> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      lowerBound: 0.0,
      upperBound: 0.06,
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    if (widget.disabled) return;

    // ✅ (1) pop animation + haptic
    HapticFeedback.selectionClick();
    await _c.forward();
    await _c.reverse();

    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final s = 1.0 - _c.value;
        return Transform.scale(scale: s, child: child);
      },
      child: InkWell(
        onTap: _tap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: widget.h,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.92),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.fieldBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 14,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Center(
            child: widget.label != null
                ? Text(
              widget.label!,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: AppColors.textDark,
              ),
            )
                : Icon(
              widget.icon,
              color: widget.iconColor ?? AppColors.textDark,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}

class _Sparkle extends StatelessWidget {
  final double? top, left, right, bottom;
  final double size;
  const _Sparkle({this.top, this.left, this.right, this.bottom, required this.size});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: Icon(Icons.auto_awesome, size: size, color: AppColors.yellow.withOpacity(0.85)),
    );
  }
}
