import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  String msg = "";

  Future<void> sendVerification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await user.sendEmailVerification();
    setState(() {
      msg = "تم إرسال رابط التفعيل على الإيميل";
    });
  }

  Future<void> refreshStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await user.reload();
    final updated = FirebaseAuth.instance.currentUser;

    if (updated != null && updated.emailVerified) {
      setState(() {
        msg = "تم تفعيل الإيميل";
      });
    } else {
      setState(() {
        msg = "لسّه مش مفعّل، افتح الإيميل واضغط الرابط";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? "";

    return Scaffold(
      appBar: AppBar(
        title: const Text("Verify Email"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("إيميلك: $email"),
            const SizedBox(height: 12),
            const Text("لازم تفعّل الإيميل قبل الدخول للتطبيق"),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: sendVerification,
              child: const Text("Send verification email"),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: refreshStatus,
              child: const Text("I verified, refresh"),
            ),
            const SizedBox(height: 12),
            if (msg.isNotEmpty) Text(msg),
          ],
        ),
      ),
    );
  }
}
