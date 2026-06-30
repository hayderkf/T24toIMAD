import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/OperationModel.dart';
import '../../providers/execution_provider.dart';

class GeneralExecutionScreen extends StatefulWidget {
  final OperationModel operation;
  final bool initialEnvIsTest; // ✅ إضافة هذا المتغير

  const GeneralExecutionScreen({
    super.key,
    required this.operation,
    this.initialEnvIsTest = true, // قيمة افتراضية
  });
  @override
  State<GeneralExecutionScreen> createState() => _GeneralExecutionScreenState();
}

class _GeneralExecutionScreenState extends State<GeneralExecutionScreen> {
  bool _isTestEnv = true;
  List<String> _logs = []; // سجل العمليات الظاهر على الشاشة
  @override
  void initState() {
    super.initState();
    _isTestEnv = widget.initialEnvIsTest; // ✅ استخدام القيمة الممرة
  }
  void _addLog(String msg, {bool isError = false}) {
    setState(() {
      _logs.add("${DateTime.now().toString().substring(11, 19)} - ${isError ? '❌' : '✅'} $msg");
    });
  }

  void _execute() async {
    setState(() => _logs.clear());
    _addLog("بدء تهيئة الاتصال...");

    final provider = Provider.of<ExecutionProvider>(context, listen: false);

    final result = await provider.executeOperation(
      operation: widget.operation,
      isTestEnv: _isTestEnv,
    );

    if (result['success']) {
      _addLog("تم الاتصال بالمصدر بنجاح.");
      _addLog("تم معالجة البيانات.");
      _addLog("تم الإرسال للهدف.");
      _addLog(result['message']);
    } else {
      _addLog(result['message'], isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.operation.name),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. بطاقة المعلومات
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Icon(Icons.hub, size: 50, color: Colors.indigo),
                    const SizedBox(height: 10),
                    Text(widget.operation.code, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 5),
                    Text("نوع الربط: ${widget.operation.srcType} ➡️ ${widget.operation.tgtType}", style: const TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 2. اختيار البيئة
            Row(
              children: [
                const Text("بيئة التنفيذ: ", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text("بيئة الاختبار (TEST)"),
                  selected: _isTestEnv,
                  selectedColor: Colors.orange.shade100,
                  onSelected: (v) => setState(() => _isTestEnv = true),
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text("البيئة الحية (PROD)"),
                  selected: !_isTestEnv,
                  selectedColor: Colors.green.shade100,
                  onSelected: (v) => setState(() => _isTestEnv = false),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 3. شاشة السجلات (Console Log)
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: _logs.isEmpty
                    ? const Center(child: Text("جاهز للتنفيذ...", style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                  itemCount: _logs.length,
                  itemBuilder: (ctx, i) => Text(_logs[i], style: const TextStyle(color: Colors.greenAccent, fontFamily: 'monospace')),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 4. زر التنفيذ
            Consumer<ExecutionProvider>(
              builder: (ctx, provider, _) {
                return SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: provider.isLoading ? null : _execute,
                    style: ElevatedButton.styleFrom(backgroundColor: _isTestEnv ? Colors.orange : Colors.indigo, foregroundColor: Colors.white),
                    icon: provider.isLoading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.play_arrow),
                    label: Text(provider.isLoading ? "جاري التنفيذ..." : "بدء المعالجة"),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}