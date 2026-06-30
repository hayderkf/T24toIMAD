import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  UserModel? _user;
  bool _isLoading = false;
  String? _errorMessage;

  // ✅ Getters المفقودة
  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  // ... المتغيرات السابقة ...

  // 1. تعديل دالة Login
  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _apiService.login(username, password);

      // ✅ الإضافة الجديدة: حفظ المستخدم في الجهاز
      await _apiService.saveUserData(_user!);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // 2. دالة الاستعادة التلقائية (Auto Login)
  Future<bool> tryAutoLogin() async {
    try {
      // محاولة قراءة البيانات من الجهاز
      final storedUser = await _apiService.getUserData();

      if (storedUser == null) return false;

      // نجحنا في الاستعادة!
      _user = storedUser;
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  // 3. تعديل Logout
  Future<void> logout() async {
    await _apiService.clearUserData(); // مسح من الجهاز
    _user = null;
    notifyListeners();
  }
}