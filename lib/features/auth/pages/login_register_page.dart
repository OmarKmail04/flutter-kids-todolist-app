import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../providers/session_provider.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/sizes.dart';
import '../../shared/widgets/app_gradient_bg.dart';

import '../widgets/auth_header.dart';
import '../widgets/auth_sheet.dart';
import '../widgets/auth_field.dart';
import '../widgets/role_chips.dart';

class LoginRegisterPage extends StatefulWidget {
  const LoginRegisterPage({super.key});

  @override
  State<LoginRegisterPage> createState() => _LoginRegisterPageState();
}

class _LoginRegisterPageState extends State<LoginRegisterPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final emailC = TextEditingController();
  final passC = TextEditingController();
  final nameC = TextEditingController();

  bool isLogin = true;
  bool _showPass = false;
  bool _loading = false;
  String error = "";

  // role فقط للـ Login
  String selectedRole = 'child';

  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: 0);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      setState(() {
        error = "";
        isLogin = _tabController.index == 0;
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    emailC.dispose();
    passC.dispose();
    nameC.dispose();
    super.dispose();
  }

  double _headerHeight(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return math.min(185.0, h * 0.26);
  }
  Future<void> _forgotPassword() async {
    final email = emailC.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter your email first"),
        ),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Password reset email sent ✉️"),
        ),
      );
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? "Failed to send reset email"),
        ),
      );
    }
  }


  Future<void> _createFamilyDoc() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance.collection('families').doc(user.uid).set(
      {
        'parentUid': user.uid,
        'parentName': nameC.text.trim(),
        'familyEmail': emailC.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> _submit() async {
    setState(() => error = "");
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      if (isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: emailC.text.trim(),
          password: passC.text.trim(),
        );

        if (!mounted) return;
        final session = context.read<SessionProvider>();
        await session.setRole(selectedRole);

        if (selectedRole == 'parent') {
          await session.clearChild();
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, '/parent');
        } else {
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, '/choose_child');
        }
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: emailC.text.trim(),
          password: passC.text.trim(),
        );

        await _createFamilyDoc();

        if (!mounted) return;
        final session = context.read<SessionProvider>();
        await session.setRole('parent');
        await session.clearChild();

        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/parent');
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? "Auth error");
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final headerH = _headerHeight(context);

    final titleStyle = GoogleFonts.nunito(
      fontSize: 20,
      fontWeight: FontWeight.w900,
      color: AppColors.textDark,
    );

    final subtitleStyle = GoogleFonts.nunito(
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
      color: AppColors.textSoft,
      height: 1.2,
    );

    return Scaffold(
      body: AppGradientBg(
        child: SafeArea(
          child: Stack(
            children: [
              // Header
              Positioned(
                left: AppSizes.side,
                right: AppSizes.side,
                top: AppSizes.top,
                height: headerH,
                child: const AuthHeader(),
              ),

              // Sheet
              Positioned(
                left: AppSizes.side,
                right: AppSizes.side,
                top: headerH - 18,
                bottom: 12,
                child: AuthSheet(
                  tabController: _tabController,
                  child: SingleChildScrollView(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            isLogin ? "Welcome back 👋" : "Create family account",
                            style: titleStyle,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isLogin
                                ? "Login as parent or child"
                                : "Register is for Parent only",
                            style: subtitleStyle,
                          ),
                          const SizedBox(height: 16),

                          if (!isLogin) ...[
                            AuthField(
                              controller: nameC,
                              hint: "Parent Name",
                              icon: Icons.person_outline,
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? "Enter parent name"
                                  : null,
                            ),
                            const SizedBox(height: 12),
                          ],

                          AuthField(
                            controller: emailC,
                            hint: "Family Email",
                            icon: Icons.mail_outline,
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return "Enter email";
                              if (!v.contains("@")) return "Invalid email";
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),

                          AuthField(
                            controller: passC,
                            hint: "Family Password",
                            icon: Icons.lock_outline,
                            obscure: !_showPass,
                            suffix: IconButton(
                              onPressed: () => setState(() => _showPass = !_showPass),
                              icon: Icon(
                                _showPass ? Icons.visibility_off : Icons.visibility,
                                color: AppColors.textSoft,
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return "Enter password";
                              if (v.length < 6) return "Min 6 characters";
                              return null;
                            },
                          ),

                          const SizedBox(height: 16),

                          if (isLogin) ...[
                            Text(
                              "Continue as",
                              style: GoogleFonts.nunito(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 10),
                            RoleChips(
                              value: selectedRole,
                              onChanged: (v) => setState(() => selectedRole = v),
                            ),
                            const SizedBox(height: 14),
                          ],

                          if (error.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.errorBg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                error,
                                style: GoogleFonts.nunito(
                                  color: AppColors.errorText,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          SizedBox(
                            height: AppSizes.btnH,
                            child: ElevatedButton(
                              onPressed: _loading ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                // ✅ was AppColors.coral
                                backgroundColor: AppColors.primary,
                                disabledBackgroundColor:
                                AppColors.primary.withOpacity(0.6),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(AppSizes.cardRadius),
                                ),
                              ),
                              child: _loading
                                  ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                                  : Text(
                                isLogin ? "Sign In" : "Create Account",
                                style: GoogleFonts.nunito(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 10),

                          if (isLogin)
                            Center(
                              child: TextButton(
                                onPressed: _forgotPassword,
                                child: Text(
                                  "Forgot password?",
                                  style: GoogleFonts.nunito(
                                    color: AppColors.textSoft,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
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
