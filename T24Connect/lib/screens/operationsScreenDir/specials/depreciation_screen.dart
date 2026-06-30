import 'dart:convert';
import 'dart:html' as html; // مخصصة للويب
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/OperationModel.dart';
import '../../../providers/execution_provider.dart';

class DepreciationExecutionScreen extends StatefulWidget {
  final OperationModel operation;
  final bool initialEnvIsTest;

  const DepreciationExecutionScreen({
    super.key,
    required this.operation,
    this.initialEnvIsTest = true,
  });

  @override
  State<DepreciationExecutionScreen> createState() => _DepreciationExecutionScreenState();
}

class _DepreciationExecutionScreenState extends State<DepreciationExecutionScreen> {
  bool _isTestEnv = true;
  List<String> _logs = [];

  bool _hasPreviewData = false;
  int _totalRecords = 0;
  double _totalAmount = 0.0;

  @override
  void initState() {
    super.initState();
    _isTestEnv = widget.initialEnvIsTest;
  }

  void _addLog(String msg, {bool isError = false}) {
    setState(() {
      _logs.add("${DateTime.now().toString().substring(11, 19)} - ${isError ? '❌' : '✅'} $msg");
    });
  }

  // 1️⃣ قراءة بيانات الاندثار
  void _previewData() async {
    setState(() {
      _logs.clear();
      _hasPreviewData = false;
    });
    _addLog("جاري الاتصال بقاعدة البيانات وقراءة قيود الاندثار...");

    final provider = Provider.of<ExecutionProvider>(context, listen: false);

    final result = await provider.executeOperation(
      operation: widget.operation,
      isTestEnv: _isTestEnv,
      action: 'PREVIEW',
    );

    if (result['success']) {
      _addLog("تمت قراءة القيود وتنسيقها بنجاح.");
      setState(() {
        _hasPreviewData = true;
        _totalRecords = result['summary']['totalRecords'] ?? 0;
        _totalAmount = (result['summary']['totalAmount'] ?? 0).toDouble();
      });
      _addLog("العدد: $_totalRecords | إجمالي الاندثار: $_totalAmount");
    } else {
      _addLog(result['message'], isError: true);
    }
  }

  // 2️⃣ تحميل الملف للويب
  void _downloadCSV() async {
    _addLog("جاري جلب الملف للتحميل...");
    final provider = Provider.of<ExecutionProvider>(context, listen: false);

    final result = await provider.executeOperation(
      operation: widget.operation,
      isTestEnv: _isTestEnv,
      action: 'PREVIEW_FILE',
    );

    if (result['success']) {
      String fileName = result['fileName'] ?? 'depreciation_preview.csv';
      String content = result['fileContent'] ?? '';

      try {
        final bytes = utf8.encode(content);
        final blob = html.Blob([bytes]);
        final url = html.Url.createObjectUrlFromBlob(blob);

        html.AnchorElement(href: url)
          ..setAttribute("download", fileName)
          ..click();

        html.Url.revokeObjectUrl(url);

        _addLog("✅ بدأ تحميل الملف!");
      } catch (e) {
        _addLog("فشل تحميل الملف: $e", isError: true);
      }
    } else {
      _addLog(result['message'], isError: true);
    }
  }

  // 3️⃣ إرسال SFTP
  void _executeSFTP() async {
    _addLog("جاري تكوين وتشفير ملف CSV للاندثار...");
    _addLog("جاري الاتصال بخادم SFTP...");

    final provider = Provider.of<ExecutionProvider>(context, listen: false);

    final result = await provider.executeOperation(
      operation: widget.operation,
      isTestEnv: _isTestEnv,
      action: 'EXECUTE',
    );

    if (result['success']) {
      _addLog("تم رفع الملف بنجاح!");
      _addLog(result['message']);
      setState(() => _hasPreviewData = false);
    } else {
      _addLog(result['message'], isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 🎨 هوية بصرية خاصة بالاندثار
    const primaryColor = Colors.blueGrey;

    return Scaffold(
      appBar: AppBar(title: Text(widget.operation.name), backgroundColor: primaryColor, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: primaryColor,
                      child: Icon(Icons.trending_down, size: 30, color: Colors.white), // أيقونة الانخفاض
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.operation.code, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          const SizedBox(height: 5),
                          Text("الآلية: قراءة من DB ➡️ تحويل لـ CSV ➡️ رفع عبر SFTP", style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                const Text("بيئة التنفيذ: ", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 10),
                ChoiceChip(label: const Text("TEST"), selected: _isTestEnv, onSelected: (v) => setState(() { _isTestEnv = true; _hasPreviewData = false; })),
                const SizedBox(width: 10),
                ChoiceChip(label: const Text("PROD"), selected: !_isTestEnv, onSelected: (v) => setState(() { _isTestEnv = false; _hasPreviewData = false; })),
              ],
            ),
            const SizedBox(height: 15),

            if (_hasPreviewData)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: primaryColor.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: primaryColor.shade200)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(children: [const Text("عدد القيود", style: TextStyle(color: Colors.grey)), Text("$_totalRecords", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryColor))]),
                    Container(width: 1, height: 50, color: primaryColor.shade200),
                    Column(children: [const Text("إجمالي مبالغ الاندثار", style: TextStyle(color: Colors.grey)), Text(_totalAmount.toStringAsFixed(2), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.redAccent))]), // لون أحمر يعبر عن الاندثار
                  ],
                ),
              ),

            const SizedBox(height: 15),

            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(12)),
                child: ListView.builder(itemCount: _logs.length, itemBuilder: (ctx, i) => Text(_logs[i], style: const TextStyle(color: Colors.greenAccent, fontFamily: 'monospace', fontSize: 12))),
              ),
            ),
            const SizedBox(height: 20),

            Consumer<ExecutionProvider>(
              builder: (ctx, provider, _) {
                if (provider.isLoading) return const Center(child: CircularProgressIndicator());

                return Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _previewData,
                        style: ElevatedButton.styleFrom(backgroundColor: primaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15)),
                        icon: const Icon(Icons.data_usage),
                        label: Text(_hasPreviewData ? "تحديث القراءة" : "قراءة بيانات الاندثار"),
                      ),
                    ),
                    if (_hasPreviewData) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _downloadCSV,
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15)),
                              icon: const Icon(Icons.download),
                              label: const Text("تحميل الـ CSV"),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _executeSFTP,
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15)),
                              icon: const Icon(Icons.cloud_upload),
                              label: const Text("إرسال لـ SFTP"),
                            ),
                          ),
                        ],
                      )
                    ]
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}