import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:finalproject/features/parent/pages/parent_dashboard_page.dart';
import 'package:finalproject/features/child/pages/child_dashboard_page.dart';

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

  // ✅ UI role only (not from database)
  String selectedRole = 'child'; // 'child' or 'parent'

  @override
  void dispose() {
    emailC.dispose();
    passC.dispose();
    nameC.dispose();
    super.dispose();
  }

  void _goNext() {
    final page = (selectedRole == 'child')
        ? const ChildDashboardPage()
        : const ParentDashboardPage();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  Future<void> _createFamilyDocIfNeeded() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // ✅ families/{familyId} where familyId = uid
    await FirebaseFirestore.instance.collection('families').doc(user.uid).set(
      {
        'parentUid': user.uid,
        'parentName': nameC.text.trim(),       // from register form
        'familyEmail': emailC.text.trim(),     // from register form
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true), // ✅ safe if doc already exists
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
      } else {
        // ✅ register
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: emailC.text.trim(),
          password: passC.text.trim(),
        );

        // ✅ Create Firestore family doc ONLY on register
        await _createFamilyDocIfNeeded();
      }

      if (!mounted) return;
      _goNext();
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? "Auth error");
    } catch (e) {
      setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isLogin ? "Login" : "Register"),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                if (!isLogin)
                  TextFormField(
                    controller: nameC,
                    decoration: const InputDecoration(labelText: "Name"),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return "Enter your name";
                      }
                      return null;
                    },
                  ),

                const SizedBox(height: 12),

                TextFormField(
                  controller: emailC,
                  decoration: const InputDecoration(labelText: "Email"),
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
                  decoration: const InputDecoration(labelText: "Password"),
                  obscureText: true,
                  validator: (v) {
                    if (v == null || v.isEmpty) return "Enter password";
                    if (v.length < 6) return "Min 6 characters";
                    return null;
                  },
                ),

                const SizedBox(height: 18),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Continue as:",
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),

                RadioListTile<String>(
                  title: const Text("Child"),
                  value: "child",
                  groupValue: selectedRole,
                  onChanged: (v) => setState(() => selectedRole = v!),
                ),
                RadioListTile<String>(
                  title: const Text("Parent"),
                  value: "parent",
                  groupValue: selectedRole,
                  onChanged: (v) => setState(() => selectedRole = v!),
                ),

                const SizedBox(height: 12),

                if (error.isNotEmpty)
                  Text(
                    error,
                    style: const TextStyle(color: Colors.red),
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
                        ? "Don't have an account? Register"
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
