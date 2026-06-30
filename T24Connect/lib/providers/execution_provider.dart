import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/OperationModel.dart';

class ExecutionProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isLoading = false;
  String? _currentRunningOpCode;

  bool get isLoading => _isLoading;
  String? get currentRunningOpCode => _currentRunningOpCode;

  // دالة التنفيذ الرئيسية (النسخة المحدثة والصحيحة)
  Future<Map<String, dynamic>> executeOperation({
    required OperationModel operation,
    required bool isTestEnv,
    String action = 'EXECUTE', // 🟢 يدعم الاستعراض أو التنفيذ
    List<int>? fileBytes,
    String? fileName,
    String? transactionType, // 🆕 يمرَّر للباكيند
    String? targetUrl,       // 🆕 يمرَّر للباكيند
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // استدعاء السيرفر الحقيقي
      final result = await _api.executeOperation(
        opCode: operation.code,
        isTestEnv: isTestEnv,
        action: action, // تمرير الإجراء
        fileBytes: fileBytes,
        fileName: fileName,
        transactionType: transactionType, // 🆕
        targetUrl: targetUrl,             // 🆕
      );
      return result;

    } catch (e) {
      return {'success': false, 'message': e.toString()};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}