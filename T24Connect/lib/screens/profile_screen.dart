import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/main_layout.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    return MainLayout(
      title: 'الملف الشخصي',
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.person, size: 100, color: Colors.grey),
            const SizedBox(height: 20),
            Text(user?.fullName ?? "مستخدم", style: const TextStyle(fontSize: 24)),
            Text(user?.role ?? "", style: const TextStyle(color: Colors.indigo)),
          ],
        ),
      ),
    );
  }
}