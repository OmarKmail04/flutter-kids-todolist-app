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
  String role = "Father";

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
        await auth.signInWithEmailAndPassword(
          email: emailC.text.trim(),
          password: passC.text.trim(),
        );
      } else {
        final cred = await auth.createUserWithEmailAndPassword(
          email: emailC.text.trim(),
          password: passC.text.trim(),
        );

        await FirebaseFirestore.instance
            .collection("users")
            .doc(cred.user!.uid)
            .set({
          "name": nameC.text.trim(),
          "role": role,
          "email": emailC.text.trim(),
          "createdAt": FieldValue.serverTimestamp(),
        });

        await cred.user!.sendEmailVerification();
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? e.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isLogin ? "Login" : "Register")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              if (!isLogin) ...[
                TextFormField(
                  controller: nameC,
                  decoration: const InputDecoration(labelText: "Name"),
                  validator: (v) =>
                  v == null || v.length < 2 ? "اسم غير صالح" : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: role,
                  items: const [
                    DropdownMenuItem(value: "Father", child: Text("Father")),
                    DropdownMenuItem(value: "Son", child: Text("Son")),
                  ],
                  onChanged: (v) => setState(() => role = v ?? "Father"),
                  decoration: const InputDecoration(labelText: "Role"),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: emailC,
                decoration: const InputDecoration(labelText: "Email"),
                validator: (v) =>
                v == null || !v.contains("@") ? "إيميل غير صالح" : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: passC,
                obscureText: true,
                decoration: const InputDecoration(labelText: "Password"),
                validator: (v) =>
                isLogin ? null : passwordStrength(v ?? ""),
              ),
              const SizedBox(height: 16),
              if (error.isNotEmpty)
                Text(error, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: submit,
                child: Text(isLogin ? "Login" : "Create account"),
              ),
              TextButton(
                onPressed: () => setState(() => isLogin = !isLogin),
                child: Text(isLogin
                    ? "Don't have an account?"
                    : "Already have an account?"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
