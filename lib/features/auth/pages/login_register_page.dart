import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../../../providers/session_provider.dart';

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

  // ✅ role فقط للـ Login
  String selectedRole = 'child'; // 'child' or 'parent'

  @override
  void dispose() {
    emailC.dispose();
    passC.dispose();
    nameC.dispose();
    super.dispose();
  }

  Future<void> _createFamilyDoc() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // ✅ families/{uid}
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

    try {
      if (isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: emailC.text.trim(),
          password: passC.text.trim(),
        );

        if (!mounted) return;
        final session = context.read<SessionProvider>();
        await session.setRole(selectedRole);

        // إذا دخل Parent → امسح آخر طفل (عشان ما يودّيه PIN بالغلط)
        if (selectedRole == 'parent') {
          await session.clearChild();
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, '/parent');
        } else {
          // Child
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, '/choose_child');
        }
      } else {
        // ✅ Register = Parent فقط (بدون Role أصلاً)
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = isLogin ? "Login" : "Create Family Account (Parent)";

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // ✅ الاسم فقط في التسجيل (Parent)
                if (!isLogin)
                  TextFormField(
                    controller: nameC,
                    decoration: const InputDecoration(labelText: "Parent Name"),
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? "Enter parent name" : null,
                  ),

                const SizedBox(height: 12),

                TextFormField(
                  controller: emailC,
                  decoration: const InputDecoration(labelText: "Family Email"),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return "Enter email";
                    if (!v.contains("@")) return "Invalid email";
                    return null;
                  },
                ),

                const SizedBox(height: 12),

                TextFormField(
                  controller: passC,
                  decoration: const InputDecoration(labelText: "Family Password"),
                  obscureText: true,
                  validator: (v) {
                    if (v == null || v.isEmpty) return "Enter password";
                    if (v.length < 6) return "Min 6 characters";
                    return null;
                  },
                ),

                const SizedBox(height: 18),

                // ✅ Role يظهر فقط في Login
                if (isLogin) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Continue as:",
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RadioListTile<String>(
                    title: const Text("Parent"),
                    value: "parent",
                    groupValue: selectedRole,
                    onChanged: (v) => setState(() => selectedRole = v!),
                  ),
                  RadioListTile<String>(
                    title: const Text("Child"),
                    value: "child",
                    groupValue: selectedRole,
                    onChanged: (v) => setState(() => selectedRole = v!),
                  ),
                ],

                if (error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error, style: const TextStyle(color: Colors.red)),
                  ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submit,
                    child: Text(isLogin ? "Login" : "Create Account"),
                  ),
                ),

                TextButton(
                  onPressed: () => setState(() => isLogin = !isLogin),
                  child: Text(
                    isLogin
                        ? "Don't have a family account? Register (Parent only)"
                        : "Already have an account? Login",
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
