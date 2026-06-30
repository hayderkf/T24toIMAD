import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// ✅ استخدام المسارات النسبية (Relative Paths) الصحيحة
import '../../../models/OperationModel.dart';
import '../../../providers/execution_provider.dart';
import 'dart:convert';
// نستورد مكتبة الويب الخاصة بـ Dart (ستظهر لك رسالة تحذيرية عادية تجاهلها)
import 'dart:html' as html;
class FixedAssetsExecutionScreen extends StatefulWidget {
  final OperationModel operation;
  final bool initialEnvIsTest;

  const FixedAssetsExecutionScreen({
    super.key,
    required this.operation,
    this.initialEnvIsTest = true,
  });

  @override
  State<FixedAssetsExecutionScreen> createState() => _FixedAssetsExecutionScreenState();
}

class _FixedAssetsExecutionScreenState extends State<FixedAssetsExecutionScreen> {
  bool _isTestEnv = true;
  List<String> _logs = [];

  // متغيرات حالة الاستعراض (المرحلة الأولى)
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

  // 1️⃣ قراءة بيانات المشتريات من قاعدة البيانات
  void _previewData() async {
    setState(() {
      _logs.clear();
      _hasPreviewData = false;
    });
    _addLog("جاري الاتصال بقاعدة البيانات وقراءة قيود المشتريات...");

    final provider = Provider.of<ExecutionProvider>(context, listen: false);

    final result = await provider.executeOperation(
      operation: widget.operation,
      isTestEnv: _isTestEnv,
      action: 'PREVIEW', // 🟢 طلب استعراض فقط
    );

    if (result['success']) {
      _addLog("تمت قراءة القيود بنجاح.");
      setState(() {
        _hasPreviewData = true;
        _totalRecords = result['summary']['totalRecords'] ?? 0;
        _totalAmount = (result['summary']['totalAmount'] ?? 0).toDouble();
      });
      _addLog("العدد: $_totalRecords | المجموع: $_totalAmount");
      _addLog("يرجى مراجعة الإحصائيات قبل تكوين ملف الـ CSV.");
    } else {
      _addLog(result['message'], isError: true);
    }
  }

  // 🆕 2️⃣ دالة جديدة: جلب الملف ومعاينته في Dialog
  void _previewCSV() async {
    _addLog("جاري جلب الملف للمعاينة...");
    final provider = Provider.of<ExecutionProvider>(context, listen: false);

    final result = await provider.executeOperation(
      operation: widget.operation,
      isTestEnv: _isTestEnv,
      action: 'PREVIEW_FILE', // 🟢 طلب ملف المعاينة
    );

    if (result['success']) {
      _addLog("تم تكوين الملف. جارٍ الفتح...");
      _showFilePreviewDialog(result['fileName'] ?? 'preview.csv', result['fileContent'] ?? 'لا يوجد محتوى');
    } else {
      _addLog(result['message'], isError: true);
    }
  }

  // 🖼️ واجهة منبثقة (Dialog) لعرض محتوى الـ CSV
  void _showFilePreviewDialog(String fileName, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.insert_drive_file, color: Colors.teal),
            const SizedBox(width: 10),
            Expanded(child: Text(fileName, style: const TextStyle(fontSize: 16))),
          ],
        ),
        backgroundColor: Colors.white,
        content: Container(
          width: double.maxFinite,
          height: 400,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: Colors.grey.shade100,
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8)
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                content,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: Colors.black87),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إغلاق', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  // 3️⃣ تكوين ملف CSV وإرساله عبر SFTP
  void _executeSFTP() async {
    _addLog("جاري تكوين ملف CSV للقيود...");
    _addLog("جاري الاتصال بخادم SFTP...");

    final provider = Provider.of<ExecutionProvider>(context, listen: false);

    final result = await provider.executeOperation(
      operation: widget.operation,
      isTestEnv: _isTestEnv,
      action: 'EXECUTE', // 🟢 طلب التنفيذ الفعلي
    );

    if (result['success']) {
      _addLog("تم رفع الملف بنجاح!");
      _addLog(result['message']);
      setState(() {
        // إخفاء الأزرار لمنع التكرار
        _hasPreviewData = false;
      });
    } else {
      _addLog(result['message'], isError: true);
    }
  }
// 🆕 2️⃣ دالة جديدة: جلب الملف وحفظه (تحميل) في الجهاز
  // 🆕 2️⃣ دالة جديدة: تحميل الملف عبر المتصفح (Flutter Web)
  void _downloadCSV() async {
    _addLog("جاري جلب الملف للتحميل...");
    final provider = Provider.of<ExecutionProvider>(context, listen: false);

    final result = await provider.executeOperation(
      operation: widget.operation,
      isTestEnv: _isTestEnv,
      action: 'PREVIEW_FILE',
    );

    if (result['success']) {
      String fileName = result['fileName'] ?? 'preview.csv';
      String content = result['fileContent'] ?? '';

      try {
        // 🌐 الطريقة القياسية لتحميل الملفات في Flutter Web
        // 1. تحويل النص إلى بايتات ثم إلى Blob (كائن بيانات في المتصفح)
        final bytes = utf8.encode(content);
        final blob = html.Blob([bytes]);

        // 2. إنشاء رابط URL مؤقت لهذا الـ Blob
        final url = html.Url.createObjectUrlFromBlob(blob);

        // 3. إنشاء عنصر Anchor (رابط) مخفي وبرمجته ليقوم بالتحميل
        final anchor = html.AnchorElement(href: url)
          ..setAttribute("download", fileName)
          ..click(); // محاكاة ضغطة الماوس لبدء التحميل

        // 4. تنظيف الذاكرة بحذف الرابط المؤقت
        html.Url.revokeObjectUrl(url);

        _addLog("✅ بدأ تحميل الملف عبر المتصفح!");

        // إظهار إشعار للمستخدم
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("بدأ تحميل الملف: $fileName"),
              backgroundColor: Colors.green.shade700,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } catch (e) {
        _addLog("فشل تحميل الملف: $e", isError: true);
      }
    } else {
      _addLog(result['message'], isError: true);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.operation.name),
        backgroundColor: Colors.teal, // لون مميز للمشتريات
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.teal,
                      child: Icon(Icons.shopping_cart, size: 30, color: Colors.white),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.operation.code, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          const SizedBox(height: 5),
                          Text(
                              "الآلية: قراءة من DB ➡️ تحويل لـ CSV ➡️ رفع عبر SFTP",
                              style: TextStyle(color: Colors.grey.shade700, fontSize: 12)
                          ),
                        ],
                      ),
                    ),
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
                  onSelected: (v) => setState(() {
                    _isTestEnv = true;
                    _hasPreviewData = false; // إعادة ضبط عند تغيير البيئة
                  }),
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text("البيئة الحية (PROD)"),
                  selected: !_isTestEnv,
                  selectedColor: Colors.green.shade100,
                  onSelected: (v) => setState(() {
                    _isTestEnv = false;
                    _hasPreviewData = false;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 15),

            // 3. كروت الإحصائيات (تظهر فقط بعد نجاح القراءة)
            if (_hasPreviewData)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.teal.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Icon(Icons.receipt_long, color: Colors.teal),
                        const SizedBox(height: 5),
                        const Text("عدد القيود", style: TextStyle(color: Colors.grey)),
                        Text("$_totalRecords", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
                      ],
                    ),
                    Container(width: 1, height: 50, color: Colors.teal.shade200), // فاصل
                    Column(
                      children: [
                        const Icon(Icons.account_balance_wallet, color: Colors.green),
                        const SizedBox(height: 5),
                        const Text("إجمالي مبالغ الشراء", style: TextStyle(color: Colors.grey)),
                        Text(
                            _totalAmount.toStringAsFixed(2),
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 15),

            // 4. شاشة السجلات (Console Log)
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade800),
                ),
                child: _logs.isEmpty
                    ? const Center(child: Text("في انتظار قراءة البيانات...", style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                  itemCount: _logs.length,
                  itemBuilder: (ctx, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Text(_logs[i], style: const TextStyle(color: Colors.greenAccent, fontFamily: 'monospace', fontSize: 12)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 5. 🟢 أزرار التحكم الديناميكية (محدثة بالزر الجديد)
            Consumer<ExecutionProvider>(
              builder: (ctx, provider, _) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                return Column(
                  children: [
                    // الزر الأول: قراءة البيانات (يظهر دائماً بعرض كامل)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _previewData,
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15)
                        ),
                        icon: const Icon(Icons.data_usage),
                        label: Text(_hasPreviewData ? "تحديث القراءة" : "قراءة بيانات المشتريات"),
                      ),
                    ),

                    // الأزرار الإضافية (تظهر فقط إذا تمت القراءة بنجاح)
                    if (_hasPreviewData) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          // 🆕 الزر الجديد: معاينة الـ CSV
                          // Expanded(
                          //   child: ElevatedButton.icon(
                          //     onPressed: _previewCSV,
                          //     style: ElevatedButton.styleFrom(
                          //         backgroundColor: Colors.orange.shade700,
                          //         foregroundColor: Colors.white,
                          //         padding: const EdgeInsets.symmetric(vertical: 15)
                          //     ),
                          //     icon: const Icon(Icons.visibility),
                          //     label: const Text("معاينة הـ CSV"),
                          //   ),
                          // ),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _downloadCSV, // 🟢 تم تغيير الدالة هنا
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange.shade700,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 15)
                              ),
                              icon: const Icon(Icons.download), // 🟢 تم تغيير الأيقونة
                              label: const Text("تحميل الـ CSV"), // 🟢 تم تغيير النص
                            ),
                          ),
                          const SizedBox(width: 10),
                          // الزر النهائي: الإرسال
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _executeSFTP,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green.shade700,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 15)
                              ),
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
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}