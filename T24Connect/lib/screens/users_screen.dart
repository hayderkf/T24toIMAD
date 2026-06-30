import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../widgets/main_layout.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final ApiService _api = ApiService();
  List<UserModel> users = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    try {
      final data = await _api.getAllUsers();
      setState(() { users = data; isLoading = false; });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  // --- ديالوج الإضافة / التعديل ---
  void _showUserDialog({UserModel? user}) {
    final isEdit = user != null;
    final usernameCtrl = TextEditingController(text: user?.username);
    final nameCtrl = TextEditingController(text: user?.fullName);
    final passCtrl = TextEditingController(); // فارغ عند التعديل يعني لا تغيير
    String selectedRole = user?.role ?? 'OPERATOR';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isEdit ? "تعديل المستخدم" : "مستخدم جديد"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isEdit) // لا يمكن تغيير اليوزر نيم عند التعديل
                TextField(controller: usernameCtrl, decoration: const InputDecoration(labelText: "اسم المستخدم (Login)")),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "الاسم الكامل")),
              TextField(
                controller: passCtrl,
                decoration: InputDecoration(labelText: isEdit ? "كلمة المرور (اتركها فارغة لعدم التغيير)" : "كلمة المرور"),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: selectedRole,
                decoration: const InputDecoration(labelText: "نوع الصلاحية"),
                items: ['ADMIN', 'OPERATOR', 'VIEWER'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                onChanged: (val) => selectedRole = val!,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("إلغاء")),
          ElevatedButton(
            onPressed: () async {
              try {
                final data = {
                  'username': usernameCtrl.text,
                  'fullName': nameCtrl.text,
                  'roleName': selectedRole,
                  if (passCtrl.text.isNotEmpty) 'password': passCtrl.text,
                };

                if (isEdit) {
                  await _api.updateUser(user!.id!, data);
                } else {
                  if (passCtrl.text.isEmpty) return; // الباسورد مطلوب للجديد
                  await _api.createUser(data);
                }
                Navigator.pop(context);
                _fetchUsers();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("تم الحفظ بنجاح"), backgroundColor: Colors.green));
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("خطأ: $e"), backgroundColor: Colors.red));
              }
            },
            child: const Text("حفظ"),
          ),
        ],
      ),
    );
  }
// --- ديالوج الصلاحيات الدقيقة (Operations) ---
  void _showPermissionsDialog(UserModel user) async {
    // 1. إظهار مؤشر تحميل منعاً لتعليق الشاشة
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator())
    );

    try {
      // 2. جلب كل العمليات + جلب صلاحيات المستخدم الحالية
      final allOps = await _api.getAllSystemOperations();
      final userCurrentOps = await _api.getUserOperations(user.id!);

      // إغلاق مؤشر التحميل
      if (mounted) Navigator.pop(context);

      // 3. تخزين الصلاحيات لكي تظهر مؤشرة (Checked)
      List<String> selectedOps = List.from(userCurrentOps);

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text("صلاحيات العمليات: ${user.fullName}"),
                content: SizedBox(
                  width: double.maxFinite,
                  height: 300,
                  child: ListView.builder(
                    itemCount: allOps.length,
                    itemBuilder: (context, index) {
                      final op = allOps[index];
                      // التعامل مع حالة الحروف القادمة من أوراكل
                      final opCode = op['OP_CODE'] ?? op['op_code'];
                      final opName = op['OP_NAME'] ?? op['op_name'] ?? opCode;

                      // ✅ السطر المسؤول عن تأشير الـ Checkbox بناءً على بيانات السيرفر
                      final isChecked = selectedOps.contains(opCode);

                      return CheckboxListTile(
                        title: Text(opName),
                        subtitle: Text(opCode, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        value: isChecked,
                        onChanged: (bool? value) {
                          setDialogState(() {
                            if (value == true) {
                              selectedOps.add(opCode);
                            } else {
                              selectedOps.remove(opCode);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text("إلغاء")),
                  ElevatedButton(
                    onPressed: () async {
                      try {
                        await _api.updateUserPermissions(user.id!, selectedOps);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("تم تحديث الصلاحيات بنجاح"), backgroundColor: Colors.green));
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("خطأ: $e"), backgroundColor: Colors.red));
                      }
                    },
                    child: const Text("تحديث الصلاحيات"),
                  )
                ],
              );
            },
          );
        },
      );
    } catch (e) {
      if (mounted) Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("خطأ في جلب البيانات: $e"), backgroundColor: Colors.red));
    }
  }
  // // --- ديالوج الصلاحيات الدقيقة (Operations) ---
  // void _showPermissionsDialog(UserModel user) async {
  //   // 1. جلب كل العمليات المتاحة في النظام
  //   final allOps = await _api.getAllSystemOperations();
  //   // 2. قائمة لتخزين ما اختاره المستخدم
  //   // ملاحظة: بما أن user.operations لدينا ليست محدثة دائماً، الأفضل جلبها من الباكيند (لكن للتبسيط سنستخدم الحالية)
  //   // أو يمكنك عمل Endpoint خاص: GET /users/:id/operations
  //   List<String> selectedOps = List.from(user.operations);
  //
  //   showDialog(
  //     context: context,
  //     builder: (ctx) {
  //       return StatefulBuilder( // مهم جداً لتحديث حالة الـ Checkbox داخل الديالوج
  //         builder: (context, setDialogState) {
  //           return AlertDialog(
  //             title: Text("صلاحيات العمليات: ${user.fullName}"),
  //             content: SizedBox(
  //               width: double.maxFinite,
  //               height: 300,
  //               child: ListView.builder(
  //                 itemCount: allOps.length,
  //                 itemBuilder: (context, index) {
  //                   final op = allOps[index];
  //                   final opCode = op['OP_CODE'];
  //                   final opName = op['OP_NAME'] ?? opCode;
  //                   final isChecked = selectedOps.contains(opCode);
  //
  //                   return CheckboxListTile(
  //                     title: Text(opName),
  //                     subtitle: Text(opCode, style: const TextStyle(fontSize: 12, color: Colors.grey)),
  //                     value: isChecked,
  //                     onChanged: (bool? value) {
  //                       setDialogState(() {
  //                         if (value == true) {
  //                           selectedOps.add(opCode);
  //                         } else {
  //                           selectedOps.remove(opCode);
  //                         }
  //                       });
  //                     },
  //                   );
  //                 },
  //               ),
  //             ),
  //             actions: [
  //               TextButton(onPressed: () => Navigator.pop(context), child: const Text("إلغاء")),
  //               ElevatedButton(
  //                 onPressed: () async {
  //                   await _api.updateUserPermissions(user.id!, selectedOps);
  //                   Navigator.pop(context);
  //                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("تم تحديث الصلاحيات")));
  //                   // لا نحتاج لإعادة تحميل المستخدمين كلهم، لأن الصلاحيات لا تظهر في القائمة الرئيسية
  //                 },
  //                 child: const Text("تحديث الصلاحيات"),
  //               )
  //             ],
  //           );
  //         },
  //       );
  //     },
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      title: 'إدارة المستخدمين',
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showUserDialog(),
        child: const Icon(Icons.add),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(child: Text(user.username[0].toUpperCase())),
              title: Text("${user.fullName} (${user.username})"),
              subtitle: Text(user.role ?? ''),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // زر الصلاحيات (المفتاح)
                  IconButton(
                    icon: const Icon(Icons.vpn_key, color: Colors.orange),
                    tooltip: "إدارة الصلاحيات",
                    onPressed: () => _showPermissionsDialog(user),
                  ),
                  // زر التعديل
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => _showUserDialog(user: user),
                  ),
                  // زر الحذف
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () async {
                      if (await showDialog(context: context, builder: (_) => AlertDialog(
                          title: const Text("حذف"), content: const Text("هل أنت متأكد؟"),
                          actions: [TextButton(onPressed: ()=>Navigator.pop(context, false), child: const Text("لا")), TextButton(onPressed: ()=>Navigator.pop(context, true), child: const Text("نعم"))]
                      )) == true) {
                        await _api.deleteUser(user.id!);
                        _fetchUsers();
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}