import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/OperationModel.dart';
import '../../providers/operations_provider.dart';

class OperationFormScreen extends StatefulWidget {
  final OperationModel? operation;

  const OperationFormScreen({super.key, this.operation});

  @override
  State<OperationFormScreen> createState() => _OperationFormScreenState();
}

class _OperationFormScreenState extends State<OperationFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // --- 1. Basic Info Controllers ---
  late TextEditingController _codeCtrl;
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;

  // --- 2. Source Controllers ---
  // Prod
  late TextEditingController _srcProdHostCtrl, _srcProdPortCtrl, _srcProdUserCtrl, _srcProdPassCtrl, _srcProdPathCtrl, _srcProdApiNameCtrl, _srcProdApiParamsCtrl;
  late TextEditingController _srcProdDbNameCtrl, _srcProdDbSchemaCtrl; // DB
  late TextEditingController _srcProdExtCtrl, _srcProdSizeCtrl; // File

  // Test
  late TextEditingController _srcTestHostCtrl, _srcTestPortCtrl, _srcTestUserCtrl, _srcTestPassCtrl, _srcTestPathCtrl, _srcTestApiNameCtrl, _srcTestApiParamsCtrl;
  late TextEditingController _srcTestDbNameCtrl, _srcTestDbSchemaCtrl; // DB
  late TextEditingController _srcTestExtCtrl, _srcTestSizeCtrl; // File

  // --- 3. Target Controllers ---
  // Prod
  late TextEditingController _tgtProdHostCtrl, _tgtProdPortCtrl, _tgtProdUserCtrl, _tgtProdPassCtrl, _tgtProdPathCtrl, _tgtProdApiNameCtrl, _tgtProdApiParamsCtrl;
  late TextEditingController _tgtProdDbNameCtrl, _tgtProdDbSchemaCtrl; // DB
  late TextEditingController _tgtProdExtCtrl, _tgtProdSizeCtrl; // File

  // Test
  late TextEditingController _tgtTestHostCtrl, _tgtTestPortCtrl, _tgtTestUserCtrl, _tgtTestPassCtrl, _tgtTestPathCtrl, _tgtTestApiNameCtrl, _tgtTestApiParamsCtrl;
  late TextEditingController _tgtTestDbNameCtrl, _tgtTestDbSchemaCtrl; // DB
  late TextEditingController _tgtTestExtCtrl, _tgtTestSizeCtrl; // File

  // --- State Variables ---
  String _selectedIcon = 'settings';
  bool _isActive = true;
  String _srcType = 'DB';
  String _tgtType = 'SFTP';

  final List<String> _connectionTypes = ['DB', 'SFTP', 'API', 'FILE', 'NON'];

  final Map<String, IconData> iconMap = {
    'settings': Icons.settings, 'money': Icons.attach_money, 'people': Icons.people,
    'report': Icons.bar_chart, 'lock': Icons.lock, 'cloud': Icons.cloud_upload,
    'file': Icons.insert_drive_file, 'email': Icons.email, 'security': Icons.security,
    'sync': Icons.sync, 'api': Icons.api,
  };

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  void _initControllers() {
    final op = widget.operation;

    // Basic
    _codeCtrl = TextEditingController(text: op?.code);
    _nameCtrl = TextEditingController(text: op?.name);
    _descCtrl = TextEditingController(text: op?.description);

    // --- Source Init ---
    // Prod
    _srcProdHostCtrl = TextEditingController(text: op?.srcProdHost);
    _srcProdPortCtrl = TextEditingController(text: op?.srcProdPort?.toString());
    _srcProdUserCtrl = TextEditingController(text: op?.srcProdUser);
    _srcProdPassCtrl = TextEditingController(text: op?.srcProdPass);
    _srcProdPathCtrl = TextEditingController(text: op?.srcProdPath);
    _srcProdApiNameCtrl = TextEditingController(text: op?.srcProdApiName);
    _srcProdApiParamsCtrl = TextEditingController(text: op?.srcProdApiParams);
    _srcProdDbNameCtrl = TextEditingController(text: op?.srcProdDbName);
    _srcProdDbSchemaCtrl = TextEditingController(text: op?.srcProdDbSchema);
    _srcProdExtCtrl = TextEditingController(text: op?.srcProdAllowedExt);
    _srcProdSizeCtrl = TextEditingController(text: op?.srcProdMaxSize?.toString());

    // Test
    _srcTestHostCtrl = TextEditingController(text: op?.srcTestHost);
    _srcTestPortCtrl = TextEditingController(text: op?.srcTestPort?.toString());
    _srcTestUserCtrl = TextEditingController(text: op?.srcTestUser);
    _srcTestPassCtrl = TextEditingController(text: op?.srcTestPass);
    _srcTestPathCtrl = TextEditingController(text: op?.srcTestPath);
    _srcTestApiNameCtrl = TextEditingController(text: op?.srcTestApiName);
    _srcTestApiParamsCtrl = TextEditingController(text: op?.srcTestApiParams);
    _srcTestDbNameCtrl = TextEditingController(text: op?.srcTestDbName);
    _srcTestDbSchemaCtrl = TextEditingController(text: op?.srcTestDbSchema);
    _srcTestExtCtrl = TextEditingController(text: op?.srcTestAllowedExt);
    _srcTestSizeCtrl = TextEditingController(text: op?.srcTestMaxSize?.toString());

    // --- Target Init ---
    // Prod
    _tgtProdHostCtrl = TextEditingController(text: op?.tgtProdHost);
    _tgtProdPortCtrl = TextEditingController(text: op?.tgtProdPort?.toString());
    _tgtProdUserCtrl = TextEditingController(text: op?.tgtProdUser);
    _tgtProdPassCtrl = TextEditingController(text: op?.tgtProdPass);
    _tgtProdPathCtrl = TextEditingController(text: op?.tgtProdPath);
    _tgtProdApiNameCtrl = TextEditingController(text: op?.tgtProdApiName);
    _tgtProdApiParamsCtrl = TextEditingController(text: op?.tgtProdApiParams);
    _tgtProdDbNameCtrl = TextEditingController(text: op?.tgtProdDbName);
    _tgtProdDbSchemaCtrl = TextEditingController(text: op?.tgtProdDbSchema);
    _tgtProdExtCtrl = TextEditingController(text: op?.tgtProdAllowedExt);
    _tgtProdSizeCtrl = TextEditingController(text: op?.tgtProdMaxSize?.toString());

    // Test
    _tgtTestHostCtrl = TextEditingController(text: op?.tgtTestHost);
    _tgtTestPortCtrl = TextEditingController(text: op?.tgtTestPort?.toString());
    _tgtTestUserCtrl = TextEditingController(text: op?.tgtTestUser);
    _tgtTestPassCtrl = TextEditingController(text: op?.tgtTestPass);
    _tgtTestPathCtrl = TextEditingController(text: op?.tgtTestPath);
    _tgtTestApiNameCtrl = TextEditingController(text: op?.tgtTestApiName);
    _tgtTestApiParamsCtrl = TextEditingController(text: op?.tgtTestApiParams);
    _tgtTestDbNameCtrl = TextEditingController(text: op?.tgtTestDbName);
    _tgtTestDbSchemaCtrl = TextEditingController(text: op?.tgtTestDbSchema);
    _tgtTestExtCtrl = TextEditingController(text: op?.tgtTestAllowedExt);
    _tgtTestSizeCtrl = TextEditingController(text: op?.tgtTestMaxSize?.toString());

    if (op != null) {
      _selectedIcon = op.iconName ?? 'settings';
      _isActive = op.isActive;
      _srcType = op.srcType;
      _tgtType = op.tgtType;
    }
  }

  @override
  void dispose() {
    // التنظيف الشامل
    _codeCtrl.dispose(); _nameCtrl.dispose(); _descCtrl.dispose();

    _srcProdHostCtrl.dispose(); _srcProdPortCtrl.dispose(); _srcProdUserCtrl.dispose(); _srcProdPassCtrl.dispose(); _srcProdPathCtrl.dispose(); _srcProdApiNameCtrl.dispose(); _srcProdApiParamsCtrl.dispose(); _srcProdDbNameCtrl.dispose(); _srcProdDbSchemaCtrl.dispose(); _srcProdExtCtrl.dispose(); _srcProdSizeCtrl.dispose();
    _srcTestHostCtrl.dispose(); _srcTestPortCtrl.dispose(); _srcTestUserCtrl.dispose(); _srcTestPassCtrl.dispose(); _srcTestPathCtrl.dispose(); _srcTestApiNameCtrl.dispose(); _srcTestApiParamsCtrl.dispose(); _srcTestDbNameCtrl.dispose(); _srcTestDbSchemaCtrl.dispose(); _srcTestExtCtrl.dispose(); _srcTestSizeCtrl.dispose();

    _tgtProdHostCtrl.dispose(); _tgtProdPortCtrl.dispose(); _tgtProdUserCtrl.dispose(); _tgtProdPassCtrl.dispose(); _tgtProdPathCtrl.dispose(); _tgtProdApiNameCtrl.dispose(); _tgtProdApiParamsCtrl.dispose(); _tgtProdDbNameCtrl.dispose(); _tgtProdDbSchemaCtrl.dispose(); _tgtProdExtCtrl.dispose(); _tgtProdSizeCtrl.dispose();
    _tgtTestHostCtrl.dispose(); _tgtTestPortCtrl.dispose(); _tgtTestUserCtrl.dispose(); _tgtTestPassCtrl.dispose(); _tgtTestPathCtrl.dispose(); _tgtTestApiNameCtrl.dispose(); _tgtTestApiParamsCtrl.dispose(); _tgtTestDbNameCtrl.dispose(); _tgtTestDbSchemaCtrl.dispose(); _tgtTestExtCtrl.dispose(); _tgtTestSizeCtrl.dispose();

    super.dispose();
  }

  void _saveForm() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = Provider.of<OperationsProvider>(context, listen: false);
    final isEdit = widget.operation != null;

    final newOp = OperationModel(
      id: widget.operation?.id,
      code: _codeCtrl.text.toUpperCase().trim(),
      name: _nameCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      iconName: _selectedIcon,
      isActive: _isActive,

      // Source
      srcType: _srcType,
      srcProdHost: _srcProdHostCtrl.text, srcProdPort: int.tryParse(_srcProdPortCtrl.text), srcProdUser: _srcProdUserCtrl.text, srcProdPass: _srcProdPassCtrl.text, srcProdPath: _srcProdPathCtrl.text, srcProdApiName: _srcProdApiNameCtrl.text, srcProdApiParams: _srcProdApiParamsCtrl.text, srcProdDbName: _srcProdDbNameCtrl.text, srcProdDbSchema: _srcProdDbSchemaCtrl.text, srcProdAllowedExt: _srcProdExtCtrl.text, srcProdMaxSize: int.tryParse(_srcProdSizeCtrl.text),
      srcTestHost: _srcTestHostCtrl.text, srcTestPort: int.tryParse(_srcTestPortCtrl.text), srcTestUser: _srcTestUserCtrl.text, srcTestPass: _srcTestPassCtrl.text, srcTestPath: _srcTestPathCtrl.text, srcTestApiName: _srcTestApiNameCtrl.text, srcTestApiParams: _srcTestApiParamsCtrl.text, srcTestDbName: _srcTestDbNameCtrl.text, srcTestDbSchema: _srcTestDbSchemaCtrl.text, srcTestAllowedExt: _srcTestExtCtrl.text, srcTestMaxSize: int.tryParse(_srcTestSizeCtrl.text),

      // Target
      tgtType: _tgtType,
      tgtProdHost: _tgtProdHostCtrl.text, tgtProdPort: int.tryParse(_tgtProdPortCtrl.text), tgtProdUser: _tgtProdUserCtrl.text, tgtProdPass: _tgtProdPassCtrl.text, tgtProdPath: _tgtProdPathCtrl.text, tgtProdApiName: _tgtProdApiNameCtrl.text, tgtProdApiParams: _tgtProdApiParamsCtrl.text, tgtProdDbName: _tgtProdDbNameCtrl.text, tgtProdDbSchema: _tgtProdDbSchemaCtrl.text, tgtProdAllowedExt: _tgtProdExtCtrl.text, tgtProdMaxSize: int.tryParse(_tgtProdSizeCtrl.text),
      tgtTestHost: _tgtTestHostCtrl.text, tgtTestPort: int.tryParse(_tgtTestPortCtrl.text), tgtTestUser: _tgtTestUserCtrl.text, tgtTestPass: _tgtTestPassCtrl.text, tgtTestPath: _tgtTestPathCtrl.text, tgtTestApiName: _tgtTestApiNameCtrl.text, tgtTestApiParams: _tgtTestApiParamsCtrl.text, tgtTestDbName: _tgtTestDbNameCtrl.text, tgtTestDbSchema: _tgtTestDbSchemaCtrl.text, tgtTestAllowedExt: _tgtTestExtCtrl.text, tgtTestMaxSize: int.tryParse(_tgtTestSizeCtrl.text),
    );

    bool success = isEdit ? await provider.updateOperation(newOp.id!, newOp) : await provider.addOperation(newOp);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEdit ? "تم التحديث بنجاح" : "تمت الإضافة بنجاح"), backgroundColor: Colors.green));
      Navigator.pop(context);
    }
  }

  // --- UI Builder Methods ---

  Widget _buildEnvTabs({
    required String title, required Color color, required String currentType, required Function(String?) onTypeChanged,
    required TextEditingController prodHost, required TextEditingController prodPort, required TextEditingController prodUser, required TextEditingController prodPass, required TextEditingController prodPath, required TextEditingController prodApiName, required TextEditingController prodApiParams, required TextEditingController prodDbName, required TextEditingController prodDbSchema, required TextEditingController prodExt, required TextEditingController prodSize,
    required TextEditingController testHost, required TextEditingController testPort, required TextEditingController testUser, required TextEditingController testPass, required TextEditingController testPath, required TextEditingController testApiName, required TextEditingController testApiParams, required TextEditingController testDbName, required TextEditingController testDbSchema, required TextEditingController testExt, required TextEditingController testSize,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(side: BorderSide(color: color, width: 1), borderRadius: BorderRadius.circular(10)),
      child: ExpansionTile(
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        subtitle: Text("Type: $currentType", style: const TextStyle(fontSize: 12, color: Colors.grey)),
        initiallyExpanded: false,
        iconColor: color,
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  value: currentType,
                  decoration: InputDecoration(labelText: "Connection Type", border: const OutlineInputBorder(), filled: true, fillColor: color.withOpacity(0.05)),
                  items: _connectionTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: onTypeChanged,
                ),
                const SizedBox(height: 15),
                if (currentType == 'NON')
                  const Padding(padding: EdgeInsets.all(20), child: Text("No detailed configuration needed.", style: TextStyle(color: Colors.grey)))
                else
                  DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        TabBar(
                          labelColor: color, indicatorColor: color, unselectedLabelColor: Colors.grey, labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                          tabs: const [Tab(icon: Icon(Icons.bug_report), text: "TEST ENV"), Tab(icon: Icon(Icons.verified), text: "PROD ENV")],
                        ),
                        Container(
                          height: 480, // مساحة كافية للحقول المتعددة
                          padding: const EdgeInsets.only(top: 10),
                          child: TabBarView(
                            children: [
                              _buildFieldsForEnv(currentType, testHost, testPort, testUser, testPass, testPath, testApiName, testApiParams, testDbName, testDbSchema, testExt, testSize, Colors.orange.shade50),
                              _buildFieldsForEnv(currentType, prodHost, prodPort, prodUser, prodPass, prodPath, prodApiName, prodApiParams, prodDbName, prodDbSchema, prodExt, prodSize, Colors.green.shade50),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldsForEnv(
      String type,
      TextEditingController host, TextEditingController port,
      TextEditingController user, TextEditingController pass,
      TextEditingController path,
      TextEditingController apiName, TextEditingController apiParams,
      TextEditingController dbName, TextEditingController dbSchema,
      TextEditingController ext, TextEditingController size,
      Color bgColor
      ) {
    bool isDb = type == 'DB';
    bool isApi = type == 'API';
    bool isFile = type == 'FILE';
    bool isSftp = type == 'SFTP';

    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)),
        child: Column(
          children: [
            // 1. Host/Port (DB & SFTP)
            if (isDb || isSftp) ...[
              Row(children: [
                Expanded(flex: 3, child: TextFormField(controller: host, decoration: InputDecoration(labelText: isDb ? "DB Server IP" : "Host IP", border: const OutlineInputBorder(), filled: true, fillColor: Colors.white))),
                const SizedBox(width: 10),
                Expanded(flex: 1, child: TextFormField(controller: port, decoration: const InputDecoration(labelText: "Port", border: OutlineInputBorder(), filled: true, fillColor: Colors.white))),
              ]),
              const SizedBox(height: 10),
            ],

            // 2. User/Pass (Everything except FILE sometimes)
            if (!isFile) ...[
              TextFormField(controller: user, decoration: const InputDecoration(labelText: "Username / Key", border: OutlineInputBorder(), filled: true, fillColor: Colors.white)),
              const SizedBox(height: 10),
              TextFormField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: "Password / Secret", border: OutlineInputBorder(), filled: true, fillColor: Colors.white)),
              const SizedBox(height: 10),
            ],

            // 3. DB Specifics
            if (isDb) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(border: Border.all(color: Colors.blue.shade200), borderRadius: BorderRadius.circular(8), color: Colors.blue.shade50),
                child: Column(children: [
                  TextFormField(controller: dbName, decoration: const InputDecoration(labelText: "DB Name / SID", hintText: "ORCL", border: OutlineInputBorder(), filled: true, fillColor: Colors.white, prefixIcon: Icon(Icons.storage))),
                  const SizedBox(height: 10),
                  TextFormField(controller: dbSchema, decoration: const InputDecoration(labelText: "Schema Name", hintText: "APP_USER", border: OutlineInputBorder(), filled: true, fillColor: Colors.white, prefixIcon: Icon(Icons.schema))),
                ]),
              ),
              const SizedBox(height: 10),
            ],

            // 4. API Specifics
            if (isApi) ...[
              TextFormField(controller: apiName, decoration: const InputDecoration(labelText: "API Name", border: OutlineInputBorder(), filled: true, fillColor: Colors.white)),
              const SizedBox(height: 10),
              TextFormField(controller: apiParams, maxLines: 2, decoration: const InputDecoration(labelText: "JSON Params", border: OutlineInputBorder(), filled: true, fillColor: Colors.white)),
              const SizedBox(height: 10),
            ],

            // 5. File Upload Specifics
            if (isFile) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(border: Border.all(color: Colors.purple.shade200), borderRadius: BorderRadius.circular(8), color: Colors.purple.shade50),
                child: Column(children: [
                  TextFormField(controller: ext, decoration: const InputDecoration(labelText: "Allowed Extensions", hintText: "csv,xlsx", border: OutlineInputBorder(), filled: true, fillColor: Colors.white, prefixIcon: Icon(Icons.extension))),
                  const SizedBox(height: 10),
                  TextFormField(controller: size, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Max Size (MB)", hintText: "10", border: OutlineInputBorder(), filled: true, fillColor: Colors.white, prefixIcon: Icon(Icons.sd_storage))),
                ]),
              ),
              const SizedBox(height: 10),
            ],

            // 6. Universal Path
            TextFormField(
                controller: path,
                decoration: InputDecoration(
                    labelText: isApi ? "Full URL" : (isDb ? "Table Name" : "Directory Path"),
                    border: const OutlineInputBorder(), filled: true, fillColor: Colors.white,
                    prefixIcon: Icon(isApi ? Icons.link : (isDb ? Icons.table_view : Icons.folder))
                )
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.operation != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? "تعديل العملية" : "إضافة عملية جديدة"), backgroundColor: Colors.indigo, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(controller: _codeCtrl, enabled: !isEdit, decoration: const InputDecoration(labelText: "كود العملية (OP_CODE)", border: OutlineInputBorder(), prefixIcon: Icon(Icons.code)), validator: (v) => v!.isEmpty ? "مطلوب" : null),
              const SizedBox(height: 10),
              TextFormField(controller: _nameCtrl, decoration: const InputDecoration(labelText: "الاسم", border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextFormField(controller: _descCtrl, decoration: const InputDecoration(labelText: "الوصف", border: OutlineInputBorder())),
              const SizedBox(height: 20),

              _buildEnvTabs(
                title: "📤 إعدادات المصدر (Source)", color: Colors.blue.shade700, currentType: _srcType, onTypeChanged: (v) => setState(() => _srcType = v!),
                prodHost: _srcProdHostCtrl, prodPort: _srcProdPortCtrl, prodUser: _srcProdUserCtrl, prodPass: _srcProdPassCtrl, prodPath: _srcProdPathCtrl, prodApiName: _srcProdApiNameCtrl, prodApiParams: _srcProdApiParamsCtrl, prodDbName: _srcProdDbNameCtrl, prodDbSchema: _srcProdDbSchemaCtrl, prodExt: _srcProdExtCtrl, prodSize: _srcProdSizeCtrl,
                testHost: _srcTestHostCtrl, testPort: _srcTestPortCtrl, testUser: _srcTestUserCtrl, testPass: _srcTestPassCtrl, testPath: _srcTestPathCtrl, testApiName: _srcTestApiNameCtrl, testApiParams: _srcTestApiParamsCtrl, testDbName: _srcTestDbNameCtrl, testDbSchema: _srcTestDbSchemaCtrl, testExt: _srcTestExtCtrl, testSize: _srcTestSizeCtrl,
              ),
              const SizedBox(height: 20),

              _buildEnvTabs(
                title: "📥 إعدادات الهدف (Target)", color: Colors.green.shade700, currentType: _tgtType, onTypeChanged: (v) => setState(() => _tgtType = v!),
                prodHost: _tgtProdHostCtrl, prodPort: _tgtProdPortCtrl, prodUser: _tgtProdUserCtrl, prodPass: _tgtProdPassCtrl, prodPath: _tgtProdPathCtrl, prodApiName: _tgtProdApiNameCtrl, prodApiParams: _tgtProdApiParamsCtrl, prodDbName: _tgtProdDbNameCtrl, prodDbSchema: _tgtProdDbSchemaCtrl, prodExt: _tgtProdExtCtrl, prodSize: _tgtProdSizeCtrl,
                testHost: _tgtTestHostCtrl, testPort: _tgtTestPortCtrl, testUser: _tgtTestUserCtrl, testPass: _tgtTestPassCtrl, testPath: _tgtTestPathCtrl, testApiName: _tgtTestApiNameCtrl, testApiParams: _tgtTestApiParamsCtrl, testDbName: _tgtTestDbNameCtrl, testDbSchema: _tgtTestDbSchemaCtrl, testExt: _tgtTestExtCtrl, testSize: _tgtTestSizeCtrl,
              ),

              const SizedBox(height: 20),
              SwitchListTile(title: const Text("تفعيل العملية"), value: _isActive, onChanged: (v) => setState(() => _isActive = v)),
              Wrap(spacing: 8, children: iconMap.keys.map((k) => ChoiceChip(label: Icon(iconMap[k], size: 18, color: _selectedIcon == k ? Colors.white : Colors.indigo), selected: _selectedIcon == k, selectedColor: Colors.indigo, onSelected: (_) => setState(() => _selectedIcon = k))).toList()),
              const SizedBox(height: 30),
              SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(onPressed: _saveForm, icon: const Icon(Icons.save), label: const Text("حفظ الإعدادات"), style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white))),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}