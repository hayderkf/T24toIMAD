import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart' as intel;
import '../../../models/OperationModel.dart';
import '../../../providers/execution_provider.dart';

/// شاشة تنفيذ "الحافز 90%".
/// تعمل على نمط شاشة الإجازات المدفوعة، لكن المصدر هنا جدول قاعدة بيانات
/// (HAF_NET_TEN_AMT_T24) يُقرأ مباشرة — بلا رفع ملف.
/// خطوتان: (1) جلب ومعاينة (PREVIEW)  ثم  (2) تنفيذ وإرسال إلى T24 (EXECUTE).
class HafezExecutionScreen extends StatefulWidget {
  final OperationModel operation;
  final bool initialEnvIsTest;

  const HafezExecutionScreen({
    super.key,
    required this.operation,
    this.initialEnvIsTest = true,
  });

  @override
  State<HafezExecutionScreen> createState() => _HafezExecutionScreenState();
}

class _HafezExecutionScreenState extends State<HafezExecutionScreen> {
  late bool _isTestEnv;
  bool _isBusy = false;

  final ScrollController _listScrollController = ScrollController();

  // 🆕 حقول مرنة يحرّرها المستخدم وقت التنفيذ (نوع الحركة + رابط T24)
  final TextEditingController _txTypeCtrl = TextEditingController();
  final TextEditingController _urlCtrl = TextEditingController();

  Map<String, dynamic>? _resultData; // آخر نتيجة (معاينة أو تنفيذ)
  bool _isPreviewResult = false;     // هل النتيجة الحالية معاينة فقط؟

  @override
  void initState() {
    super.initState();
    _isTestEnv = widget.initialEnvIsTest;
    _loadEnvDefaults();
  }

  // تعبئة نوع الحركة والرابط من إعدادات العملية حسب البيئة المختارة
  void _loadEnvDefaults() {
    final op = widget.operation;
    _txTypeCtrl.text = (_isTestEnv ? op.tgtTestApiParams : op.tgtProdApiParams) ?? 'ACHZ';
    _urlCtrl.text = (_isTestEnv ? op.tgtTestPath : op.tgtProdPath) ?? '';
  }

  @override
  void dispose() {
    _listScrollController.dispose();
    _txTypeCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  // --- استدعاء الباكيند (PREVIEW أو EXECUTE) ---
  Future<void> _run(String action) async {
    setState(() => _isBusy = true);
    final provider = Provider.of<ExecutionProvider>(context, listen: false);

    try {
      final result = await provider.executeOperation(
        operation: widget.operation,
        isTestEnv: _isTestEnv,
        action: action, // PREVIEW أو EXECUTE — بلا fileBytes (قراءة من القاعدة)
        transactionType: _txTypeCtrl.text.trim(), // 🆕 نوع الحركة من الحقل
        targetUrl: _urlCtrl.text.trim(),           // 🆕 رابط T24 من الحقل
      );

      if (!mounted) return;
      setState(() {
        _resultData = result;
        _isPreviewResult = action == 'PREVIEW';
        _isBusy = false;
      });

      // رسالة فشل عامة قادمة من الباكيند
      if (result['success'] == false) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message']?.toString() ?? "فشلت العملية")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("خطأ: $e")));
    }
  }

  // --- تأكيد قبل التنفيذ الفعلي ---
  Future<void> _confirmAndExecute() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("تأكيد التنفيذ"),
        content: Text(
          _isTestEnv
              ? "سيتم إرسال قيود الحافز إلى بيئة الاختبار (TEST). متابعة؟"
              : "⚠️ تنبيه: سيتم الإرسال إلى البيئة الفعلية (PROD). هل أنت متأكد؟",
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("إلغاء")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _isTestEnv ? Colors.orange : Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("تنفيذ"),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _run('EXECUTE');
    }
  }

  // --- عرض JSON (الطلب / الرد) ---
  void _showJsonViewer(String title, dynamic payload, Color color) {
    String prettyJson = const JsonEncoder.withIndent('  ').convert(payload);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(children: [
          Icon(Icons.data_object, color: color),
          const SizedBox(width: 10),
          Text(title, style: const TextStyle(fontSize: 16)),
        ]),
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("إغلاق")),
        ],
      ),
    );
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null) return "0";
    final format = intel.NumberFormat("#,##0.000", "en_US");
    return format.format(double.tryParse(amount.toString()) ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("الحافز 90%"),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildEnvSwitcher(),
                const SizedBox(height: 16),
                // 🆕 حقل نوع الحركة (TransactionType)
                TextField(
                  controller: _txTypeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: "نوع الحركة (Transaction Type)",
                    hintText: "ACHZ / ACPL ...",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.swap_horiz),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                // 🆕 حقل رابط T24 (يتجاوز المخزَّن — مرونة عند تغيير فريق T24 للرابط)
                TextField(
                  controller: _urlCtrl,
                  keyboardType: TextInputType.url,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: "رابط T24 (Full URL)",
                    hintText: "http://host:port/.../path",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.link),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: _isBusy ? null : () => _run('PREVIEW'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.indigo,
                            side: const BorderSide(color: Colors.indigo),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.cloud_download),
                          label: const Text("جلب ومعاينة", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          // التنفيذ متاح فقط بعد معاينة فيها سجلات صالحة
                          onPressed: (_isBusy || !_canExecute()) ? null : _confirmAndExecute,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: _isBusy
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.send),
                          label: Text(_isBusy ? "جارٍ..." : "تنفيذ وإرسال", style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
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

  bool _canExecute() {
    if (_resultData == null) return false;
    final report = _resultData!['report'] ?? {};
    final matched = int.tryParse(report['matchedCount']?.toString() ?? '0') ?? 0;
    return matched > 0;
  }

  Widget _buildEnvSwitcher() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text("بيئة العمل: ", style: TextStyle(fontWeight: FontWeight.bold)),
        Switch(
          activeColor: Colors.orange,
          value: _isTestEnv,
          onChanged: _isBusy
              ? null
              : (v) => setState(() {
                    _isTestEnv = v;
                    _resultData = null; // تغيير البيئة يُلغي المعاينة السابقة
                    _loadEnvDefaults(); // 🆕 تحديث الحقول لإعدادات البيئة الجديدة
                  }),
        ),
        Text(
          _isTestEnv ? "TEST" : "PROD",
          style: TextStyle(fontWeight: FontWeight.bold, color: _isTestEnv ? Colors.orange : Colors.green),
        ),
      ],
    );
  }

  Widget _buildResultsSection() {
    final report = _resultData!['report'] ?? {};
    final unmatchedDetails = report['unmatchedDetails'] as List<dynamic>? ?? [];

    final apiPayload = report['apiPayload'];
    final apiResponse = report['apiResponse'];

    final int totalLines = int.tryParse(report['totalLines']?.toString() ?? '0') ?? 0;
    final int matchedCount = int.tryParse(report['matchedCount']?.toString() ?? '0') ?? 0;
    final int unmatchedCount = int.tryParse(report['unmatchedCount']?.toString() ?? '0') ?? 0;

    final List<dynamic> successData = _resultData!['data'] ?? [];
    double totalAmount = 0.0;
    for (var item in successData) {
      totalAmount += double.tryParse(item['amount'].toString()) ?? 0.0;
    }

    final String apiStatus = report['apiStatus']?.toString() ?? (_isPreviewResult ? "PREVIEW" : "UNKNOWN");
    final bool isApiSent = apiStatus == "SENT_SUCCESS";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(thickness: 1),
        Text(
          _isPreviewResult ? "معاينة البيانات" : "تقرير التنفيذ",
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),

        Row(
          children: [
            _statCard("الكلي", "$totalLines", Colors.blue.shade50, Colors.blue.shade900),
            const SizedBox(width: 10),
            _statCard("صالح", "$matchedCount", Colors.green.shade50, Colors.green.shade900),
            const SizedBox(width: 10),
            _statCard("غير صالح", "$unmatchedCount",
                unmatchedCount > 0 ? Colors.red.shade100 : Colors.grey.shade200,
                unmatchedCount > 0 ? Colors.red.shade900 : Colors.grey),
          ],
        ),
        const SizedBox(height: 10),

        // حالة الإرسال (تظهر فقط بعد التنفيذ)
        if (!_isPreviewResult)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isApiSent ? Colors.green.shade50 : Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isApiSent ? Colors.green : Colors.orange),
            ),
            child: Row(children: [
              Icon(isApiSent ? Icons.cloud_done : Icons.cloud_off, color: isApiSent ? Colors.green : Colors.orange, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isApiSent ? "تم الإرسال لـ T24 بنجاح" : "لم يتم الإرسال (راجع الرد)",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isApiSent ? Colors.green.shade800 : Colors.orange.shade900),
                ),
              ),
            ]),
          ),

        // أزرار عرض JSON
        if (matchedCount > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(children: [
              if (apiPayload != null)
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: OutlinedButton.icon(
                      onPressed: () => _showJsonViewer("هيكلية الطلب (Request)", apiPayload, Colors.indigo),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.indigo,
                        side: const BorderSide(color: Colors.indigo),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text("عرض / نسخ JSON المُرسَل", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              if (apiPayload != null && apiResponse != null) const SizedBox(width: 10),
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
            ]),
          ),

        const SizedBox(height: 10),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          decoration: BoxDecoration(color: Colors.indigo.shade50, borderRadius: BorderRadius.circular(8)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("إجمالي مبالغ الحافز:", style: TextStyle(fontWeight: FontWeight.bold)),
              Text("${_formatCurrency(totalAmount)} د.ع",
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
            ],
          ),
        ),

        const SizedBox(height: 15),

        // قائمة السجلات الصالحة (معاينة) أو الرفض
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
              color: Colors.white,
            ),
            child: Scrollbar(
              controller: _listScrollController,
              thumbVisibility: true,
              child: ListView(
                controller: _listScrollController,
                padding: EdgeInsets.zero,
                children: [
                  // السجلات الصالحة
                  ...successData.map((item) => ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          backgroundColor: Colors.green.shade100,
                          radius: 12,
                          child: Text("${item['line']}", style: const TextStyle(fontSize: 10, color: Colors.green)),
                        ),
                        title: Text("حساب: ${item['fullAcc']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        trailing: Text("${_formatCurrency(item['amount'])} د.ع",
                            style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
                      )),
                  // السجلات المرفوضة
                  if (unmatchedDetails.isNotEmpty) ...[
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: Row(children: [
                        const Icon(Icons.warning, color: Colors.red, size: 18),
                        const SizedBox(width: 6),
                        Text("سجلات مرفوضة (${unmatchedDetails.length})",
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                      ]),
                    ),
                    ...unmatchedDetails.map((item) => ListTile(
                          dense: true,
                          leading: CircleAvatar(
                            backgroundColor: Colors.red.shade100,
                            radius: 12,
                            child: Text("${item['line']}", style: const TextStyle(fontSize: 10, color: Colors.red)),
                          ),
                          title: Text("حساب: ${item['account']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          subtitle: Text("${item['reason'] ?? 'غير صالح'}", style: const TextStyle(fontSize: 11, color: Colors.red)),
                        )),
                  ],
                ],
              ),
            ),
          ),
        ),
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
        child: Column(children: [
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 4),
          Text(title, style: TextStyle(fontSize: 11, color: textColor.withOpacity(0.8)), textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
