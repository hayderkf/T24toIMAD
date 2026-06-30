import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class MainLayout extends StatelessWidget {
  final String title;
  final Widget body;
  final Widget? floatingActionButton;

  const MainLayout({
    super.key,
    required this.title,
    required this.body,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;

    // قائمة التنقل (تظهر حسب الصلاحية)
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      drawer: Drawer(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: Colors.indigo),
              accountName: Text(user?.fullName ?? "مستخدم"),
              accountEmail: Text("${user?.username} (${user?.role})"),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(
                    (user?.username != null && user!.username.isNotEmpty)
                        ? user!.username[0].toUpperCase()
                        : "U",
                    style: const TextStyle(fontSize: 24, color: Colors.indigo)
                ),
              ),
            ),

            // 1. الصفحة الرئيسية
            _buildNavItem(context, 'الرئيسية', Icons.home, '/home'),

            // 2. إدارة المستخدمين (للأدمن فقط)
            if (user?.isAdmin == true)
              _buildNavItem(context, 'إدارة المستخدمين', Icons.people_alt, '/users'),

            // 🆕 3. إدارة/تهيئة العمليات (هذا هو الرابط الناقص!)
            // يظهر للأدمن فقط لكي يضيف ويحذف العمليات
            if (user?.isAdmin == true)
              _buildNavItem(context, 'تهيئة العمليات', Icons.build_circle, '/manage_operations'),

            // 4. العمليات والتنفيذ (الشاشة التي تحتوي الأزرار الفعلية)
            // تظهر لمن لديه صلاحية أو الأدمن
            if (user?.isAdmin == true || (user?.operations.isNotEmpty ?? false))
              _buildNavItem(context, 'العمليات والتنفيذ', Icons.play_circle_fill, '/operations'),

            // // 5. إعدادات عامة (اختياري)
            // if (user?.isAdmin == true)
            //   _buildNavItem(context, 'إعدادات أخرى', Icons.settings, '/settings'),
            const Divider(),

            // 5. الصفحة الشخصية (للجميع)
            _buildNavItem(context, 'الملف الشخصي', Icons.person, '/profile'),

            const Spacer(),
            ListTile(
              leading: const Icon(Icons.exit_to_app, color: Colors.red),
              title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
              onTap: () {
                auth.logout();
                Navigator.pushReplacementNamed(context, '/login');
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      body: body,
      floatingActionButton: floatingActionButton,
    );
  }

  Widget _buildNavItem(BuildContext context, String title, IconData icon, String route) {
    final currentRoute = ModalRoute.of(context)?.settings.name;
    final isSelected = currentRoute == route;

    return ListTile(
      leading: Icon(icon, color: isSelected ? Colors.indigo : Colors.grey),
      title: Text(title, style: TextStyle(
          color: isSelected ? Colors.indigo : Colors.black87,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
      )),
      selected: isSelected,
      onTap: () {
        Navigator.pop(context); // إغلاق الـ Drawer
        if (!isSelected) {
          Navigator.pushReplacementNamed(context, route);
        }
      },
    );
  }
}