import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/OperationModel.dart';
import '../../providers/operations_provider.dart';
import '../../widgets/main_layout.dart';
import 'operation_form_screen.dart';

class OperationsListScreen extends StatefulWidget {
  const OperationsListScreen({super.key});

  @override
  State<OperationsListScreen> createState() => _OperationsListScreenState();
}

class _OperationsListScreenState extends State<OperationsListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        Provider.of<OperationsProvider>(context, listen: false).fetchOperations()
    );
  }

  final Map<String, IconData> iconMap = {
    'settings': Icons.settings, 'money': Icons.attach_money, 'people': Icons.people,
    'report': Icons.bar_chart, 'lock': Icons.lock, 'cloud': Icons.cloud_upload,
    'file': Icons.insert_drive_file, 'email': Icons.email, 'security': Icons.security,
    'sync': Icons.sync, 'api': Icons.api,
  };

  void _navigateToForm({OperationModel? operation}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => OperationFormScreen(operation: operation)),
    );
  }

  // دالة مساعدة لرسم أيقونة النوع
  Widget _getTypeIcon(String type) {
    IconData icon;
    Color color;
    switch (type) {
      case 'DB': icon = Icons.storage; color = Colors.orange; break;
      case 'SFTP': icon = Icons.folder_shared; color = Colors.blue; break;
      case 'API': icon = Icons.api; color = Colors.green; break;
      default: icon = Icons.device_unknown; color = Colors.grey;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(type, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
      ],
    );
  }

  // دالة مساعدة لرسم مؤشرات البيئة (Test / Prod)
  Widget _buildEnvBadges(OperationModel op) {
    // نعتبر البيئة "مهيئة" إذا كان الحقل الأساسي (Host أو Path) ممتلئاً
    bool hasProd = (op.srcProdHost?.isNotEmpty ?? false) || (op.srcProdPath?.isNotEmpty ?? false);
    bool hasTest = (op.srcTestHost?.isNotEmpty ?? false) || (op.srcTestPath?.isNotEmpty ?? false);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasTest) Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(color: Colors.orange.shade100, borderRadius: BorderRadius.circular(4), border: Border.all(color: Colors.orange)),
          child: const Text("TEST", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.orange)),
        ),
        if (hasProd) Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(4), border: Border.all(color: Colors.green)),
          child: const Text("PROD", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.green)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      title: 'إدارة عمليات الربط',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToForm(),
        backgroundColor: Colors.indigo,
        icon: const Icon(Icons.add_link, color: Colors.white),
        label: const Text("ربط جديد", style: TextStyle(color: Colors.white)),
      ),
      body: Consumer<OperationsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) return const Center(child: CircularProgressIndicator());

          if (provider.operations.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.hub, size: 80, color: Colors.grey.shade300),
                  const SizedBox(height: 15),
                  const Text("لا توجد عمليات ربط", style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: provider.operations.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final op = provider.operations[index];
              final isActive = op.isActive;

              // تحديد الهوست الذي سنعرضه في الواجهة (البرودكشن كأولوية)
              final displayHost = op.tgtProdHost?.isNotEmpty == true
                  ? op.tgtProdHost
                  : (op.tgtTestHost ?? '-');

              return Card(
                elevation: 2,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: isActive ? Colors.transparent : Colors.grey.shade300),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: isActive ? Colors.green : Colors.grey, width: 5)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- الرأس ---
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: isActive ? Colors.indigo.shade50 : Colors.grey.shade100,
                              child: Icon(iconMap[op.iconName] ?? Icons.settings, color: isActive ? Colors.indigo : Colors.grey, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(op.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isActive ? Colors.black87 : Colors.grey)),
                                      const SizedBox(width: 8),
                                      _buildEnvBadges(op), // عرض بادجات البيئة
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(4)),
                                    child: Text(op.code, style: TextStyle(fontSize: 10, fontFamily: 'monospace', color: Colors.grey.shade800)),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton(
                              icon: const Icon(Icons.more_vert, color: Colors.grey),
                              onSelected: (value) {
                                if (value == 'edit') _navigateToForm(operation: op);
                                else if (value == 'delete') _confirmDelete(context, provider, op.id!);
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, color: Colors.blue), SizedBox(width: 10), Text("تعديل")])),
                                const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, color: Colors.red), SizedBox(width: 10), Text("حذف")])),
                              ],
                            ),
                          ],
                        ),

                        const Divider(height: 20),

                        // --- تفاصيل التدفق (Source -> Target) ---
                        Row(
                          children: [
                            // Source
                            Expanded(
                              flex: 2,
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                const Text("Source", style: TextStyle(fontSize: 10, color: Colors.grey)),
                                _getTypeIcon(op.srcType),
                              ]),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Icon(Icons.arrow_forward, size: 18, color: Colors.grey.shade400),
                            ),

                            // Target
                            Expanded(
                              flex: 3,
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                const Text("Target", style: TextStyle(fontSize: 10, color: Colors.grey)),
                                Row(
                                  children: [
                                    _getTypeIcon(op.tgtType),
                                    const SizedBox(width: 5),
                                    if (displayHost != null && displayHost != '-')
                                      Expanded(
                                        child: Text("($displayHost)", overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                      ),
                                  ],
                                ),
                              ]),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, OperationsProvider provider, int id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("تأكيد الحذف"),
        content: const Text("سيتم حذف العملية نهائياً."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("إلغاء")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              await provider.deleteOperation(id);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text("حذف"),
          ),
        ],
      ),
    );
  }
}