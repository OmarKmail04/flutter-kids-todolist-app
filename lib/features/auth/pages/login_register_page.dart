import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LoginRegisterPage extends StatefulWidget {
  const LoginRegisterPage({super.key});

  @override
  State<LoginRegisterPage> createState() => _LoginRegisterPageState();
}

class _LoginRegisterPageState extends State<LoginRegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final emailC = TextEditingController();
  final passC = TextEditingController();
  final nameC = TextEditingController();

  bool isLogin = true;
  String error = "";
  String role = "Parent";

  @override
  void dispose() {
    emailC.dispose();
    passC.dispose();
    nameC.dispose();
    super.dispose();
  }

  String? passwordStrength(String p) {
    if (p.length < 8) return "كلمة المرور لازم 8 أحرف على الأقل";
    if (!RegExp(r'[A-Z]').hasMatch(p)) return "لازم حرف كبير";
    if (!RegExp(r'[a-z]').hasMatch(p)) return "لازم حرف صغير";
    if (!RegExp(r'\d').hasMatch(p)) return "لازم رقم";
    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(p)) {
      return "لازم رمز خاص";
    }
    return null;
  }

  Future<void> submit() async {
    setState(() => error = "");
    if (!_formKey.currentState!.validate()) return;

    try {
      final auth = FirebaseAuth.instance;

      if (isLogin) {
        // Login flow
        await auth.signInWithEmailAndPassword(
          email: emailC.text.trim(),
          password: passC.text.trim(),
        );

        // Navigate based on selected role (not fetched from database)
        if (!mounted) return;
        if (role == 'Child') {
          Navigator.pushReplacementNamed(context, '/child-dashboard');
        } else {
          Navigator.pushReplacementNamed(context, '/parent-dashboard');
        }
      } else {
        // Registration flow - use default Parent role or add role selector here if needed
        final cred = await auth.createUserWithEmailAndPassword(
          email: emailC.text.trim(),
          password: passC.text.trim(),
        );

        // Save user with default Parent role during registration
        await FirebaseFirestore.instance
            .collection("users")
            .doc(cred.user!.uid)
            .set({
          "name": nameC.text.trim(),
          "role": "Parent", // Default role for registration
          "email": emailC.text.trim(),
          "createdAt": FieldValue.serverTimestamp(),
        });

        await cred.user!.sendEmailVerification();

        // Navigate to parent dashboard by default
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/parent-dashboard');
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? e.code);
    } catch (e) {
      setState(() => error = "حدث خطأ: ${e.toString()}");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isLogin ? "تسجيل الدخول" : "إنشاء حساب"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Name field (only for registration)
              if (!isLogin) ...[
                TextFormField(
                  controller: nameC,
                  decoration: const InputDecoration(
                    labelText: "الاسم",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (v) =>
                  v == null || v.length < 2 ? "اسم غير صالح" : null,
                ),
                const SizedBox(height: 16),
              ],

              // Role selector (only for login)
              if (isLogin) Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: Text(
                        "اختر الدور:",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    RadioListTile<String>(
                      title: const Text("ولي الأمر"),
                      subtitle: const Text("للأهل والمشرفين"),
                      value: "Parent",
                      groupValue: role,
                      onChanged: (v) => setState(() => role = v ?? "Parent"),
                      secondary: const Icon(Icons.family_restroom),
                    ),
                    RadioListTile<String>(
                      title: const Text("طفل"),
                      subtitle: const Text("للأطفال"),
                      value: "Child",
                      groupValue: role,
                      onChanged: (v) => setState(() => role = v ?? "Parent"),
                      secondary: const Icon(Icons.child_care),
                    ),
                  ],
                ),
              ),
              if (isLogin) const SizedBox(height: 16),

              TextFormField(
                controller: emailC,
                decoration: const InputDecoration(
                  labelText: "البريد الإلكتروني",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                v == null || !v.contains("@") ? "إيميل غير صالح" : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: passC,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "كلمة المرور",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
                validator: (v) => isLogin ? null : passwordStrength(v ?? ""),
              ),
              const SizedBox(height: 20),

              if (error.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          error,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),

              if (error.isNotEmpty) const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: submit,
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    isLogin ? "تسجيل الدخول" : "إنشاء حساب",
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              TextButton(
                onPressed: () => setState(() {
                  isLogin = !isLogin;
                  error = "";
                }),
                child: Text(
                  isLogin
                      ? "ليس لديك حساب؟ سجل الآن"
                      : "لديك حساب بالفعل؟ سجل دخول",
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}