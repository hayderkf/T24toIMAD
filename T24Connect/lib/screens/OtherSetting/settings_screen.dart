// import 'package:flutter/material.dart';
// import '../../services/api_service.dart';
// import '../../widgets/main_layout.dart';
//
// class SettingsScreen extends StatefulWidget {
//   const SettingsScreen({super.key});
//
//   @override
//   State<SettingsScreen> createState() => _SettingsScreenState();
// }
//
// class _SettingsScreenState extends State<SettingsScreen> {
//   final ApiService _api = ApiService();
//   List<Map<String, dynamic>> operations = [];
//   bool isLoading = true;
//
//   @override
//   void initState() {
//     super.initState();
//     _fetchOperations();
//   }
//
//   Future<void> _fetchOperations() async {
//     try {
//       // ✅ تصحيح الخطأ: استخدام الاسم الجديد المعتمد في ApiService
//       final data = await _api.getAllSystemOperations();
//
//       setState(() {
//         // تحويل البيانات القادمة إلى النوع المناسب للقائمة
//         operations = List<Map<String, dynamic>>.from(data);
//         isLoading = false;
//       });
//     } catch (e) {
//       setState(() => isLoading = false);
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("خطأ: $e")));
//       }
//     }
//   }
//
//   void _showOperationDialog({Map<String, dynamic>? operation}) {
//     final isEdit = operation != null;
//     final codeCtrl = TextEditingController(text: operation?['OP_CODE']);
//     final nameCtrl = TextEditingController(text: operation?['OP_NAME']);
//     final pathCtrl = TextEditingController(text: operation?['SFTP_PATH']); // أو استخدم الحقول الجديدة
//
//     showDialog(
//       context: context,
//       builder: (_) => AlertDialog(
//         title: Text(isEdit ? "تعديل العملية" : "إضافة عملية جديدة"),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             if (!isEdit)
//               TextField(
//                 controller: codeCtrl,
//                 decoration: const InputDecoration(
//                   labelText: "كود العملية (OP_CODE)",
//                   hintText: "مثال: OP_SALARY",
//                   border: OutlineInputBorder(),
//                 ),
//               ),
//             const SizedBox(height: 10),
//             TextField(
//               controller: nameCtrl,
//               decoration: const InputDecoration(
//                 labelText: "اسم العملية (للعرض)",
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             const SizedBox(height: 10),
//             TextField(
//               controller: pathCtrl,
//               decoration: const InputDecoration(
//                 labelText: "مسار (SFTP/API)",
//                 border: OutlineInputBorder(),
//               ),
//             ),
//           ],
//         ),
//         actions: [
//           TextButton(onPressed: () => Navigator.pop(context), child: const Text("إلغاء")),
//           ElevatedButton(
//             onPressed: () async {
//               try {
//                 // ✅ تجهيز البيانات كـ Map
//                 final data = {
//                   'code': codeCtrl.text,
//                   'name': nameCtrl.text,
//                   'path': pathCtrl.text,
//                   // ملاحظة: يمكنك إضافة باقي الحقول هنا (srcType, tgtType...)
//                 };
//
//                 if (isEdit) {
//                   await _api.updateOperation(operation['OP_ID'], data);
//                 } else {
//                   await _api.createOperation(data);
//                 }
//
//                 if (mounted) {
//                   Navigator.pop(context);
//                   _fetchOperations(); // تحديث القائمة
//                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("تم الحفظ بنجاح"), backgroundColor: Colors.green));
//                 }
//               } catch (e) {
//                 if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("حدث خطأ: $e"), backgroundColor: Colors.red));
//               }
//             },
//             child: const Text("حفظ"),
//           ),
//         ],
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return MainLayout(
//       title: 'إعدادات النظام والعمليات',
//       floatingActionButton: FloatingActionButton(
//         onPressed: () => _showOperationDialog(),
//         child: const Icon(Icons.add),
//       ),
//       body: isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : ListView.builder(
//         padding: const EdgeInsets.all(16),
//         itemCount: operations.length,
//         itemBuilder: (context, index) {
//           final op = operations[index];
//           return Card(
//             elevation: 2,
//             margin: const EdgeInsets.only(bottom: 12),
//             child: ListTile(
//               leading: CircleAvatar(
//                 backgroundColor: Colors.indigo.shade100,
//                 child: const Icon(Icons.settings_applications, color: Colors.indigo),
//               ),
//               title: Text(op['OP_NAME'] ?? op['OP_CODE']),
//               subtitle: Text("Code: ${op['OP_CODE']}"),
//               trailing: Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   IconButton(
//                     icon: const Icon(Icons.edit, color: Colors.blue),
//                     onPressed: () => _showOperationDialog(operation: op),
//                   ),
//                   IconButton(
//                     icon: const Icon(Icons.delete, color: Colors.red),
//                     onPressed: () async {
//                       final confirm = await showDialog(
//                           context: context,
//                           builder: (_) => AlertDialog(
//                               title: const Text("حذف"),
//                               content: const Text("هل أنت متأكد؟"),
//                               actions: [
//                                 TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("لا")),
//                                 TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("نعم"))
//                               ]));
//
//                       if (confirm == true) {
//                         await _api.deleteOperation(op['OP_ID']);
//                         _fetchOperations();
//                       }
//                     },
//                   ),
//                 ],
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }