import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/OperationModel.dart';
import '../../providers/operations_provider.dart';
import '../../widgets/main_layout.dart';
import 'operation_form_screen.dart';

class OperationsManagementScreen extends StatefulWidget {
  const OperationsManagementScreen({super.key});

  @override
  State<OperationsManagementScreen> createState() => _OperationsManagementScreenState();
}

class _OperationsManagementScreenState extends State<OperationsManagementScreen> {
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

  Widget _getTypeIcon(String type) {
    IconData icon;
    Color color;
    switch (type) {
      case 'DB': icon = Icons.storage; color = Colors.orange; break;
      case 'SFTP': icon = Icons.folder_shared; color = Colors.blue; break;
      case 'API': icon = Icons.api; color = Colors.green; break;
      default: icon = Icons.help_outline; color = Colors.grey;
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

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      title: 'إدارة عمليات الربط',
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToForm(),
        backgroundColor: Colors.indigo,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Consumer<OperationsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) return const Center(child: CircularProgressIndicator());

          if (provider.operations.isEmpty) {
            return const Center(child: Text("لا توجد عمليات مضافة", style: TextStyle(fontSize: 16, color: Colors.grey)));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: provider.operations.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final op = provider.operations[index];
              final isActive = op.isActive;

              // معالجة العرض: عرض هوست البرودكشن كأولوية
              final targetHost = op.tgtProdHost?.isNotEmpty == true
                  ? op.tgtProdHost
                  : (op.tgtTestHost ?? 'Local/Dynamic');

              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: isActive ? Colors.transparent : Colors.grey.shade300),
                ),
                child: InkWell(
                  onTap: () => _navigateToForm(operation: op),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        // --- الرأس ---
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: isActive ? Colors.indigo.shade50 : Colors.grey.shade200,
                              child: Icon(iconMap[op.iconName] ?? Icons.settings, color: isActive ? Colors.indigo : Colors.grey),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(op.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isActive ? Colors.black : Colors.grey)),
                                  Text(op.code, style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontFamily: 'monospace')),
                                ],
                              ),
                            ),
                            IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _navigateToForm(operation: op)),
                            IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _confirmDelete(context, provider, op.id!)),
                          ],
                        ),

                        const Divider(),

                        // --- التفاصيل ---
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Source
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                const Text("Source", style: TextStyle(fontSize: 10, color: Colors.grey)),
                                _getTypeIcon(op.srcType),
                              ]),
                            ),
                            Icon(Icons.arrow_forward, size: 16, color: Colors.grey.shade400),
                            // Target
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                const Text("Target", style: TextStyle(fontSize: 10, color: Colors.grey)),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (targetHost != null)
                                      Flexible(child: Text("$targetHost ", overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Colors.grey))),
                                    _getTypeIcon(op.tgtType),
                                  ],
                                ),
                              ]),
                            ),
                          ],
                        )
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
        content: const Text("هل أنت متأكد من الحذف؟"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("إلغاء")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              provider.deleteOperation(id);
              Navigator.pop(context);
            },
            child: const Text("حذف"),
          ),
        ],
      ),
    );
  }
}