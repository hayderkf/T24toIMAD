import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart' as intel;
import '../../../models/OperationModel.dart';
import '../../../providers/execution_provider.dart';

class PaidLeaveExecutionScreen extends StatefulWidget {
  final OperationModel operation;
  final bool initialEnvIsTest;

  const PaidLeaveExecutionScreen({
    super.key,
    required this.operation,
    this.initialEnvIsTest = true,
  });

  @override
  State<PaidLeaveExecutionScreen> createState() => _PaidLeaveExecutionScreenState();
}

class _PaidLeaveExecutionScreenState extends State<PaidLeaveExecutionScreen> {
  late bool _isTestEnv;
  String? _fileName;
  Uint8List? _fileBytes;
  bool _isUploading = false;

  final ScrollController _listScrollController = ScrollController();

  Map<String, dynamic>? _resultData;

  @override
  void initState() {
    super.initState();
    _isTestEnv = widget.initialEnvIsTest;
  }

  @override
  void dispose() {
    _listScrollController.dispose();
    super.dispose();
  }

  // --- دالة عرض JSON (عامة للطلب والرد) ---
  void _showJsonViewer(String title, dynamic payload, Color color) {
    String prettyJson = const JsonEncoder.withIndent('  ').convert(payload);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.data_object, color: color),
            const SizedBox(width: 10),
            Text(title, style: const TextStyle(fontSize: 16)),
          ],
        ),
        content: Container(
          width: double.maxFinite,
          constraints: const BoxConstraints(maxHeight: 400),
          child: SingleChildScrollView(
            child: SelectableText(
              prettyJson,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              textDirection: TextDirection.ltr,
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: prettyJson));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("تم النسخ")));
            },
            icon: Icon(Icons.copy, size: 18, color: color),
            label: Text("نسخ", style: TextStyle(color: color)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("إغلاق"),
          ),
        ],
      ),
    );
  }

  // --- اختيار الملف ---
  void _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'csv'],
    );

    if (result != null) {
      setState(() {
        _fileName = result.files.first.name;
        _fileBytes = result.files.first.bytes;
        _resultData = null;
      });
    }
  }

  // --- عملية الرفع (PREVIEW = معاينة بلا إرسال، EXECUTE = إرسال فعلي) ---
  void _upload(String action) async {
    if (_fileBytes == null) return;

    setState(() => _isUploading = true);
    final provider = Provider.of<ExecutionProvider>(context, listen: false);

    try {
      final result = await provider.executeOperation(
        operation: widget.operation,
        isTestEnv: _isTestEnv,
        action: action, // 🆕 PREVIEW أو EXECUTE
        fileBytes: _fileBytes,
        fileName: _fileName,
      );

      setState(() {
        _resultData = result;
        _isUploading = false;
      });
    } catch (e) {
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("خطأ: $e")));
    }
  }

  // --- تأكيد قبل الإرسال الفعلي ---
  Future<void> _confirmAndSend() async {
    if (_fileBytes == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("تأكيد الإرسال"),
        content: Text(_isTestEnv
            ? "سيتم إرسال القيود إلى بيئة الاختبار (TEST). متابعة؟"
            : "⚠️ تنبيه: سيتم الإرسال إلى البيئة الفعلية (PROD). هل أنت متأكد؟"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("إلغاء")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: _isTestEnv ? Colors.orange : Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("إرسال"),
          ),
        ],
      ),
    );
    if (ok == true) _upload('EXECUTE');
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null) return "0";
    final format = intel.NumberFormat("#,##0.000", "en_US");
    return format.format(amount);
  }

  void _clearFile() {
    setState(() {
      _fileName = null;
      _fileBytes = null;
      _resultData = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("معالجة الإجازات"),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          if (_fileBytes != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _clearFile,
              tooltip: "إلغاء الملف",
            )
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // القسم العلوي
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildFilePickerSection(),
                const SizedBox(height: 20),
                Row(
                  children: [
                    // معاينة (بلا إرسال) — تُظهر الـ JSON المتكوّن فقط
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: (_fileBytes == null || _isUploading) ? null : () => _upload('PREVIEW'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.teal,
                            side: const BorderSide(color: Colors.teal),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.visibility),
                          label: const Text("معاينة (بلا إرسال)", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // رفع وإرسال فعلي (بتأكيد)
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: (_fileBytes == null || _isUploading) ? null : _confirmAndSend,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          icon: _isUploading
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.cloud_upload),
                          label: Text(_isUploading ? "جارٍ..." : "رفع وإرسال",
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // قسم النتائج
          if (_resultData != null)
            Expanded(
              child: Container(
                color: Colors.grey.shade50,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: _buildResultsSection(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilePickerSection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("بيئة العمل: ", style: TextStyle(fontWeight: FontWeight.bold)),
            Switch(
              activeColor: Colors.orange,
              value: _isTestEnv,
              onChanged: (v) => setState(() => _isTestEnv = v),
            ),
            Text(
              _isTestEnv ? "TEST" : "PROD",
              style: TextStyle(fontWeight: FontWeight.bold, color: _isTestEnv ? Colors.orange : Colors.green),
            ),
          ],
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: _pickFile,
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              color: _fileName == null ? Colors.grey.shade50 : Colors.teal.shade50,
              border: Border.all(
                  color: _fileName == null ? Colors.grey : Colors.teal,
                  style: _fileName == null ? BorderStyle.solid : BorderStyle.solid
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                    _fileName == null ? Icons.cloud_upload_outlined : Icons.description,
                    size: 40,
                    color: _fileName == null ? Colors.grey : Colors.teal
                ),
                const SizedBox(height: 8),
                Text(
                  _fileName ?? "اضغط لاختيار ملف الرواتب (TXT)",
                  style: TextStyle(
                      fontSize: 14,
                      color: _fileName == null ? Colors.black54 : Colors.teal.shade900,
                      fontWeight: _fileName == null ? FontWeight.normal : FontWeight.bold
                  ),
                ),
                if (_fileName != null)
                  const Text("جاهز للرفع", style: TextStyle(fontSize: 10, color: Colors.green)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsSection() {
    final report = _resultData!['report'] ?? {};
    final unmatchedDetails = report['unmatchedDetails'] as List<dynamic>? ?? [];

    // استخراج بيانات الـ API (الطلب والرد)
    final apiPayload = report['apiPayload'];
    final apiResponse = report['apiResponse'];

    final int totalLines = int.tryParse(report['totalLines'].toString()) ?? 0;
    final int matchedCount = int.tryParse(report['matchedCount'].toString()) ?? 0;
    final int unmatchedCount = int.tryParse(report['unmatchedCount'].toString()) ?? 0;

    final List<dynamic> successData = _resultData!['data'] ?? [];
    double totalAmount = 0.0;
    for (var item in successData) {
      totalAmount += double.tryParse(item['amount'].toString()) ?? 0.0;
    }

    final String apiStatus = report['apiStatus'] ?? "UNKNOWN";
    final bool isApiSent = apiStatus == "SENT_SUCCESS";
    final bool isPreview = apiStatus == "PREVIEW"; // 🆕 معاينة بلا إرسال

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(thickness: 1),
        const Text("تقرير المعالجة", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),

        Row(
          children: [
            _statCard("الكلي", "$totalLines", Colors.blue.shade50, Colors.blue.shade900),
            const SizedBox(width: 10),
            _statCard("مطابق", "$matchedCount", Colors.green.shade50, Colors.green.shade900),
            const SizedBox(width: 10),
            _statCard("غير مطابق", "$unmatchedCount",
                unmatchedCount > 0 ? Colors.red.shade100 : Colors.grey.shade200,
                unmatchedCount > 0 ? Colors.red.shade900 : Colors.grey
            ),
          ],
        ),
        const SizedBox(height: 10),

        // حالة API
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isApiSent ? Colors.green.shade50 : (isPreview ? Colors.blue.shade50 : Colors.orange.shade50),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isApiSent ? Colors.green : (isPreview ? Colors.blue : Colors.orange)),
          ),
          child: Row(
            children: [
              Icon(
                isApiSent ? Icons.cloud_done : (isPreview ? Icons.visibility : Icons.cloud_off),
                color: isApiSent ? Colors.green : (isPreview ? Colors.blue : Colors.orange),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isApiSent
                      ? "تم الإرسال لـ T24 بنجاح"
                      : (isPreview ? "معاينة فقط — لم يُرسل إلى T24" : "لم يتم الإرسال (يوجد أخطاء)"),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isApiSent ? Colors.green.shade800 : (isPreview ? Colors.blue.shade800 : Colors.orange.shade900),
                  ),
                ),
              ),
            ],
          ),
        ),

        // ✅ أزرار عرض JSON (الطلب + الرد)
        if (matchedCount > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              children: [
                // زر عرض الطلب (Request)
                if (apiPayload != null)
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: OutlinedButton.icon(
                        onPressed: () => _showJsonViewer("الملف/JSON المُرسَل إلى T24", apiPayload, Colors.teal),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.teal,
                          side: const BorderSide(color: Colors.teal),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.upload, size: 16),
                        label: const Text("📋 عرض / نسخ المُرسَل", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),

                // مسافة بين الزرين إذا كان كلاهما موجوداً
                if (apiPayload != null && apiResponse != null)
                  const SizedBox(width: 10),

                // زر عرض الرد (Response)
                if (apiResponse != null)
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: ElevatedButton.icon(
                        onPressed: () => _showJsonViewer("رد السيرفر (Response)", apiResponse, Colors.green),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.download_done, size: 16),
                        label: const Text("الرد (Response)", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
              ],
            ),
          ),

        const SizedBox(height: 10),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.teal.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("إجمالي المبالغ:", style: TextStyle(fontWeight: FontWeight.bold)),
              Text(
                _formatCurrency(totalAmount) + " د.ع",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.teal),
              ),
            ],
          ),
        ),

        const SizedBox(height: 15),

        // القائمة (Expanded)
        if (unmatchedCount > 0) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.warning, color: Colors.red, size: 20),
                  const SizedBox(width: 5),
                  Text("الحسابات المرفوضة ($unmatchedCount):", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                ],
              ),
              TextButton.icon(
                onPressed: () {
                  String errorText = unmatchedDetails.map((e) => "سطر ${e['line']}: حساب ${e['shortAcc']}").join("\n");
                  Clipboard.setData(ClipboardData(text: errorText));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("تم النسخ")));
                },
                icon: const Icon(Icons.copy, size: 16, color: Colors.red),
                label: const Text("نسخ", style: TextStyle(color: Colors.red, fontSize: 12)),
              )
            ],
          ),
          const SizedBox(height: 5),

          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red.shade200),
                borderRadius: BorderRadius.circular(8),
                color: Colors.white,
              ),
              child: Scrollbar(
                controller: _listScrollController,
                thumbVisibility: true,
                child: ListView.separated(
                  controller: _listScrollController,
                  padding: const EdgeInsets.all(0),
                  itemCount: unmatchedDetails.length,
                  separatorBuilder: (ctx, i) => const Divider(height: 1),
                  itemBuilder: (ctx, index) {
                    final item = unmatchedDetails[index];
                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        backgroundColor: Colors.red.shade100,
                        radius: 12,
                        child: Text("${item['line']}", style: const TextStyle(fontSize: 10, color: Colors.red)),
                      ),
                      title: Text("حساب: ${item['shortAcc']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("المبلغ: ${_formatCurrency(item['amount'])}"),
                      trailing: const Text("غير موجود", style: TextStyle(color: Colors.red, fontSize: 12)),
                    );
                  },
                ),
              ),
            ),
          ),
        ] else if (matchedCount > 0) ...[
          const Spacer(),
          Center(
            child: Column(
              children: [
                Icon(Icons.verified, size: 60, color: Colors.green.shade200),
                const SizedBox(height: 10),
                Text(
                    "✅ جميع السجلات مطابقة وسليمة",
                    style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 16)
                ),
              ],
            ),
          ),
          const Spacer(),
        ]
      ],
    );
  }

  Widget _statCard(String title, String value, Color bgColor, Color textColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 4),
            Text(title, style: TextStyle(fontSize: 11, color: textColor.withOpacity(0.8)), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}