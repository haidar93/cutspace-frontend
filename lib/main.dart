import 'package:flutter/material.dart';
import 'screens/auth/login_screen.dart'; 

void main() {
  runApp(const CutspaceApp());
}

class CutspaceApp extends StatelessWidget {
  const CutspaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CUTSPACE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF8F5F2), 
        primaryColor: const Color(0xFF2C2C2C),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6D4C41),
          primary: const Color(0xFF2C2C2C),
        ),
        useMaterial3: true,
      ),
      home: const LoginScreen(), 
    );
  }
}