// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import '../providers/auth_provider.dart';
// import '../screens/login_screen.dart';
// // استدعاء شاشة إدارة المستخدمين إذا كانت موجودة
// import '../screens/users_management_screen.dart';
//
// class DashboardScreen extends StatelessWidget {
//   const DashboardScreen({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     // 1. الوصول للمستخدم الحالي
//     final auth = Provider.of<AuthProvider>(context);
//     final user = auth.user;
//
//     // حماية: إذا لم يكن هناك مستخدم، نعود للوجن
//     if (user == null) {
//       Future.microtask(() => Navigator.pushReplacementNamed(context, '/login'));
//       return const SizedBox();
//     }
//
//     return Scaffold(
//       appBar: AppBar(
//         title: Text("مرحباً، ${user.fullName ?? user.username}"),
//         backgroundColor: Colors.indigo,
//         foregroundColor: Colors.white,
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.logout),
//             onPressed: () {
//               auth.logout();
//               Navigator.pushReplacementNamed(context, '/login');
//             },
//           )
//         ],
//       ),
//       // القائمة الجانبية تظهر فقط للأدمن أو من يملك صلاحية إدارة المستخدمين
//       drawer: user.hasOperation('OP_USER_MGMT') || user.isAdmin
//           ? _buildAdminDrawer(context)
//           : null,
//
//       body: Padding(
//         padding: const EdgeInsets.all(20.0),
//         child: Center(
//           child: ConstrainedBox(
//             constraints: const BoxConstraints(maxWidth: 800), // تحديد العرض للويب
//             child: GridView.count(
//               crossAxisCount: 2, // زرين في كل صف
//               crossAxisSpacing: 20,
//               mainAxisSpacing: 20,
//               childAspectRatio: 1.5,
//               children: [
//
//                 // --- زر نقل الرواتب ---
//                 if (user.hasOperation('OP_SALARY'))
//                   _buildOperationCard(
//                     context: context,
//                     title: 'نقل الرواتب',
//                     icon: Icons.attach_money,
//                     color: Colors.green,
//                     onTap: () {
//                       // هنا نستدعي دالة النقل في Provider
//                       _showConfirmDialog(context, "نقل الرواتب", "هل أنت متأكد من بدء عملية نقل الرواتب؟");
//                     },
//                   ),
//
//                 // --- زر بيانات الموارد البشرية ---
//                 if (user.hasOperation('OP_HR'))
//                   _buildOperationCard(
//                     context: context,
//                     title: 'بيانات HR',
//                     icon: Icons.people,
//                     color: Colors.blue,
//                     onTap: () {
//                       _showConfirmDialog(context, "نقل بيانات HR", "بدء نقل ملفات الموارد البشرية؟");
//                     },
//                   ),
//
//                 // --- زر التقارير ---
//                 if (user.hasOperation('OP_REPORT'))
//                   _buildOperationCard(
//                     context: context,
//                     title: 'التقارير الشهرية',
//                     icon: Icons.bar_chart,
//                     color: Colors.orange,
//                     onTap: () {},
//                   ),
//
//                 // --- زر الإعدادات (مثال للصلاحية المؤجلة) ---
//                 if (user.hasOperation('OP_MANAGE_CONFIG'))
//                   _buildOperationCard(
//                     context: context,
//                     title: 'إعدادات النظام',
//                     icon: Icons.settings,
//                     color: Colors.grey,
//                     onTap: () {},
//                   ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   // ودجت لرسم الكارت
//   Widget _buildOperationCard({
//     required BuildContext context,
//     required String title,
//     required IconData icon,
//     required Color color,
//     required VoidCallback onTap,
//   }) {
//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(15),
//       child: Container(
//         decoration: BoxDecoration(
//           color: color.withOpacity(0.1),
//           borderRadius: BorderRadius.circular(15),
//           border: Border.all(color: color, width: 2),
//         ),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(icon, size: 50, color: color),
//             const SizedBox(height: 10),
//             Text(
//               title,
//               style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // قائمة الأدمن الجانبية
//   Widget _buildAdminDrawer(BuildContext context) {
//     return Drawer(
//       child: ListView(
//         children: [
//           const DrawerHeader(child: Icon(Icons.security, size: 50, color: Colors.indigo)),
//           ListTile(
//             leading: const Icon(Icons.supervised_user_circle),
//             title: const Text('إدارة المستخدمين'),
//             onTap: () {
//               Navigator.pop(context); // إغلاق الدرج
//               // تأكد أن لديك UsersManagementScreen معرفة في routes
//               Navigator.pushNamed(context, '/users_management');
//             },
//           ),
//         ],
//       ),
//     );
//   }
//
//   // مربع حوار للتأكيد (Simulated Action)
//   void _showConfirmDialog(BuildContext context, String title, String content) {
//     showDialog(
//       context: context,
//       builder: (_) => AlertDialog(
//         title: Text(title),
//         content: Text(content),
//         actions: [
//           TextButton(onPressed: () => Navigator.pop(context), child: const Text("إلغاء")),
//           ElevatedButton(
//             onPressed: () {
//               Navigator.pop(context);
//               // TODO: استدعاء الـ API الحقيقي هنا
//               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("جاري التنفيذ...")));
//             },
//             child: const Text("تأكيد"),
//           )
//         ],
//       ),
//     );
//   }
// }