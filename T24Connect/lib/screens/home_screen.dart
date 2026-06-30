import 'package:flutter/material.dart';
import '../widgets/main_layout.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MainLayout(
      title: 'الرئيسية',
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.home, size: 80, color: Colors.indigo),
            SizedBox(height: 20),
            Text("مرحباً بك في النظام", style: TextStyle(fontSize: 24)),
          ],
        ),
      ),
    );
  }
}