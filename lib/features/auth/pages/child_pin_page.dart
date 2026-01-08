import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/session_provider.dart';

class ChildPinPage extends StatefulWidget {
  const ChildPinPage({super.key});

  @override
  State<ChildPinPage> createState() => _ChildPinPageState();
}

class _ChildPinPageState extends State<ChildPinPage> {
  final pinC = TextEditingController();
  String error = "";
  bool loading = false;
  String childName = "Child";

  @override
  void dispose() {
    pinC.dispose();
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final doc = await _getChildDoc();
      final data = doc?.data();
      if (!mounted) return;
      setState(() => childName = (data?['name'] ?? 'Child').toString());
    });
  }

  Future<void> _checkPin() async {
    setState(() {
      error = "";
      loading = true;
    });

    try {
      final doc = await _getChildDoc();
      if (doc == null || !doc.exists) {
        setState(() {
          error = "Child not found. Choose a child again.";
          loading = false;
        });
        return;
      }

      final data = doc.data()!;
      final entered = pinC.text.trim();
      final storedPin = (data['pin'] ?? data['pinHash'] ?? '').toString();

      if (entered.isEmpty) {
        setState(() {
          error = "Enter PIN";
          loading = false;
        });
        return;
      }

      if (entered != storedPin) {
        setState(() {
          error = "Wrong PIN";
          loading = false;
        });
        return;
      }

      // ✅ PIN صحيح
      if (!mounted) return;
      setState(() => loading = false);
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
      appBar: AppBar(
        title: Text("Hi $childName 👋"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            await context.read<SessionProvider>().clearChild();
            if (!context.mounted) return;
            Navigator.pushReplacementNamed(context, '/choose_child');
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Logout / Switch Role',
            icon: const Icon(Icons.logout),
            onPressed: loading ? null : _logoutAndReset,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Enter your PIN to continue",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinC,
              keyboardType: TextInputType.number,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: "Child PIN",
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _checkPin(),
            ),
            if (error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(error, style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : _checkPin,
                child: loading
                    ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Text("Login"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
