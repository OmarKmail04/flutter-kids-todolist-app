import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  String msg = "";
  StreamSubscription? _verifySub;

  @override
  void initState() {
    super.initState();

    _verifySub = Stream.periodic(const Duration(seconds: 4)).listen((_) async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await user.reload();
      final updatedUser = FirebaseAuth.instance.currentUser;

      if (updatedUser != null && updatedUser.emailVerified) {
        if (!mounted) return;

        Navigator.of(context).pushReplacementNamed('/');
      }
    });
  }

  @override
  void dispose() {
    _verifySub?.cancel();
    super.dispose();
  }

  Future<void> sendVerification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final actionCodeSettings = ActionCodeSettings(
      url: 'https://your-project-id.firebaseapp.com',
      handleCodeInApp: true,
      androidPackageName: 'com.example.finalproject',
      androidInstallApp: true,
      androidMinimumVersion: '1',
    );

    await user.sendEmailVerification(actionCodeSettings);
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
              child: const Text("إعادة إرسال رابط التفعيل"),
            ),
            const SizedBox(height: 12),
            if (msg.isNotEmpty)
              Text(
                msg,
                style: const TextStyle(color: Colors.green),
              ),
            const SizedBox(height: 20),
            const Text(
              "بعد الضغط على رابط التفعيل، ارجع للتطبيق وسيتم التحقق تلقائيًا.",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
