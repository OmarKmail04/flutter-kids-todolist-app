import 'package:flutter/material.dart';
import 'core/firebase/firebase_init.dart';
//import 'features/auth/pages/login_register_page.dart';
import 'features/auth/pages/auth_gate.dart';


import 'features/child/pages/child_dashboard_page.dart';

import 'features/parent/pages/parent_dashboard_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseInit.init();
  runApp(const MyApp());
}
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(  // ⬅️ بدون const هنا
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      routes: {
        '/': (context) =>  AuthGate(),
       // '/child_dashboard': (context) => ChildDashboardPage(childId: ),
        '/child_dashboard': (context) => ChildDashboardPage(),
        '/parent_dashboard': (context) => ParentDashboardPage(),


      },

    );
  }
}