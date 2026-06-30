import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Providers & Models
import '../../providers/operations_provider.dart';
import '../../models/OperationModel.dart';

// Layout
import '../../widgets/main_layout.dart';

// Destination Screens
import 'general_execution_screen.dart';
import 'specials/depreciation_screen.dart';
import 'specials/fixed_assets_screen.dart';
import 'specials/paid_leave_screen.dart';
import 'specials/hafez_screen.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  bool _isTestEnv = true;

  @override
  void initState() {
    super.initState();
    // جلب العمليات فور فتح الشاشة (الباكيند سيرسل المسموح فقط تلقائياً)
    Future.microtask(() =>
        Provider.of<OperationsProvider>(context, listen: false).fetchOperations()
    );
  }

  final Map<String, IconData> iconMap = {
    'settings': Icons.settings,
    'money': Icons.attach_money,
    'people': Icons.people,
    'report': Icons.bar_chart,
    'lock': Icons.lock,
    'cloud': Icons.cloud_upload,
    'file': Icons.insert_drive_file,
    'email': Icons.email,
    'security': Icons.security,
    'sync': Icons.sync,
    'api': Icons.api,
  };

  void _navigateToExecution(OperationModel op) {
    if (op.code == 'PAID_LEAVE') {
      Navigator.push(context, MaterialPageRoute(builder: (context) => PaidLeaveExecutionScreen(operation: op, initialEnvIsTest: _isTestEnv)));
      return;
    }
    // الحافز 90% — قراءة مباشرة من جدول DB ثم الإرسال إلى T24
    if (op.code == 'HAFEZ') {
      Navigator.push(context, MaterialPageRoute(builder: (context) => HafezExecutionScreen(operation: op, initialEnvIsTest: _isTestEnv)));
      return;
    }
    // 👇 الإضافة الجديدة هنا 👇
    if (op.code == 'FIXED_ASSETS_PURE') {
      Navigator.push(context, MaterialPageRoute(builder: (context) => FixedAssetsExecutionScreen(operation: op, initialEnvIsTest: _isTestEnv)));
      return;
    }

    if (op.code == 'FIXED_ASSETS_DUPR') {
      Navigator.push(context, MaterialPageRoute(builder: (context) => DepreciationExecutionScreen(operation: op, initialEnvIsTest: _isTestEnv)));
      return;
    }
    if (op.srcType == 'FILE') {
      // Navigator.push(...);
    } else {
      //Navigator.push(context, MaterialPageRoute(builder: (context) => GeneralExecutionScreen(operation: op, initialEnvIsTest: _isTestEnv)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      title: 'لوحة العمليات',
      body: Column(
        children: [
          _buildEnvironmentSwitcher(),
          const SizedBox(height: 10),
          Expanded(
            child: Consumer<OperationsProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                // الباكيند أرسل لنا المسموح فقط، لا حاجة للفلترة هنا!
                // نستبعد فقط الغير مفعلة برمجياً من الواجهة كزيادة أمان
                final activeOps = provider.operations.where((op) => op.isActive).toList();

                if (activeOps.isEmpty) {
                  return _buildEmptyState();
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: activeOps.length,
                  itemBuilder: (context, index) {
                    return _buildOperationListItem(activeOps[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnvironmentSwitcher() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)]),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("بيئة التنفيذ الافتراضية", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text("سيتم تطبيقها عند فتح العملية", style: TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
          Container(
            decoration: BoxDecoration(
              color: _isTestEnv ? Colors.orange.shade50 : Colors.green.shade50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _isTestEnv ? Colors.orange : Colors.green),
            ),
            child: Row(
              children: [
                _buildEnvOption("TEST", true, Colors.orange),
                _buildEnvOption("PROD", false, Colors.green),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnvOption(String label, bool isTest, Color color) {
    bool isSelected = _isTestEnv == isTest;
    return InkWell(
      onTap: () => setState(() => _isTestEnv = isTest),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(color: isSelected ? color : Colors.transparent, borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.white : color)),
      ),
    );
  }

  Widget _buildOperationListItem(OperationModel op) {
    Color accentColor = Colors.indigo;
    String typeLabel = "DB";
    IconData typeIcon = Icons.storage;

    if (op.srcType == 'FILE') { accentColor = Colors.purple; typeLabel = "FILE"; typeIcon = Icons.upload_file; }
    else if (op.srcType == 'API') { accentColor = Colors.teal; typeLabel = "API"; typeIcon = Icons.api; }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: () => _navigateToExecution(op),
        leading: CircleAvatar(radius: 24, backgroundColor: accentColor.withOpacity(0.1), child: Icon(iconMap[op.iconName] ?? Icons.settings, color: accentColor, size: 24)),
        title: Text(op.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Row(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 6), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: accentColor.withOpacity(0.08), borderRadius: BorderRadius.circular(4), border: Border.all(color: accentColor.withOpacity(0.3), width: 0.5)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(typeIcon, size: 10, color: accentColor), const SizedBox(width: 4), Text(typeLabel, style: TextStyle(fontSize: 10, color: accentColor, fontWeight: FontWeight.bold))]),
            ),
            const SizedBox(width: 10),
            Padding(padding: const EdgeInsets.only(top: 6), child: Text(op.code, style: const TextStyle(fontSize: 11, color: Colors.grey))),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.security, size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 10),
          const Text("لا توجد لديك صلاحيات لتنفيذ عمليات", style: TextStyle(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 5),
          const Text("يرجى مراجعة مدير النظام لإضافة الصلاحيات", style: TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }
}