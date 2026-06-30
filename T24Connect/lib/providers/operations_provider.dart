import 'package:flutter/material.dart';
import 'package:t24_connect/models/OperationModel.dart';
import '../services/api_service.dart';

class OperationsProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  List<OperationModel> _operations = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  List<OperationModel> get operations => _operations;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // 1. جلب العمليات
  Future<void> fetchOperations() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _api.getAllSystemOperations(); // تأكد أن الاسم مطابق لما في ApiService
      _operations = data.map((e) => OperationModel.fromJson(e)).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 2. إضافة عملية
  Future<bool> addOperation(OperationModel op) async {
    try {
      // ✅ التصحيح هنا: نستخدم toJson() لإرسال البيانات كـ Map واحدة
      await _api.createOperation(op.toJson());
      await fetchOperations(); // تحديث القائمة
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // 3. تعديل عملية
  Future<bool> updateOperation(int id, OperationModel op) async {
    try {
      // ✅ التصحيح هنا أيضاً
      await _api.updateOperation(id, op.toJson());
      await fetchOperations();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // 4. حذف عملية
  // 4. حذف عملية
  Future<bool> deleteOperation(int id) async {
    try {
      // 1. الطلب يذهب للسيرفر والسيرفر يحذف من قاعدة البيانات
      await _api.deleteOperation(id);

      // 2. ✅ هذا السطر هو الحل: نحذف العنصر من القائمة الموجودة في ذاكرة التطبيق فوراً
      _operations.removeWhere((element) => element.id == id);

      // 3. ✅ هذا السطر يخبر الشاشة (ListView) أن البيانات تغيرت، فتقوم بإعادة الرسم
      notifyListeners();

      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

}