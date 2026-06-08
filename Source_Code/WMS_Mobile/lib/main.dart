import 'package:flutter/material.dart';
import 'views/login_screen.dart'; // Import màn hình Login vào đây

void main() {
  runApp(const WmsApp());
}

class WmsApp extends StatelessWidget {
  const WmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WMS Staff App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const LoginScreen(), // Đổi dòng này thành LoginScreen
      debugShowCheckedModeBanner: false,
    );
  }
}