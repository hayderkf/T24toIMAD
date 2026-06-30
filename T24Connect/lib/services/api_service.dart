import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart'; // ✅ المكتبة الجديدة
import '../models/user_model.dart';

class ApiService {
  // ⚠️ تأكد من الـ IP الصحيح (استخدم IP الشبكة وليس localhost للأندرويد)
  // 🔧 اختبار محلي — الباكيند يعمل على هذا الجهاز (كان: http://172.29.38.155:3024/api)
  // static const String baseUrl = "http://localhost:3024/api";
  static const String baseUrl = "http://172.29.38.155:3024/api";

  // ✅ دالة الهيدر (تجلب التوكن من SharedPreferences)
  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('token');

    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ==========================================================
  // 🔐 Auth & Local Data (التخزين والاسترجاع)
  // ==========================================================

  Future<UserModel> login(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return UserModel.fromJson(data);
      } else {
        throw Exception(data['message'] ?? 'فشل تسجيل الدخول');
      }
    } catch (e) {
      throw Exception('خطأ في الاتصال: $e');
    }
  }

  // ✅ حفظ البيانات (يعمل على الويب حتى مع حظر الكوكيز)
  Future<void> saveUserData(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();

    // 1. حفظ التوكن
    if (user.token != null) {
      await prefs.setString('token', user.token!);
    }

    // 2. حفظ كائن المستخدم كاملاً
    await prefs.setString('user_data', jsonEncode(user.toJson()));

    print("💾 User Data & Token Saved to SharedPreferences");
  }

  // ✅ استرجاع البيانات
  Future<UserModel?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();

    String? userDataStr = prefs.getString('user_data');
    String? token = prefs.getString('token');

    if (userDataStr == null || token == null) {
      return null;
    }

    // 🔐 لا نثق بجلسة محفوظة بتوكن منتهي الصلاحية — نُعيد المستخدم لشاشة الدخول
    if (_isJwtExpired(token)) {
      print("⌛ Token expired — clearing local session");
      await clearUserData();
      return null;
    }

    try {
      Map<String, dynamic> userMap = jsonDecode(userDataStr);
      return UserModel.fromJson(userMap).copyWith(token: token);
    } catch (e) {
      print("❌ Error reading saved data: $e");
      await clearUserData();
      return null;
    }
  }

  // 🔐 فحص انتهاء صلاحية الـ JWT محلياً (دون مكتبات) بقراءة الحقل exp
  bool _isJwtExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      var payload = parts[1].replaceAll('-', '+').replaceAll('_', '/');
      while (payload.length % 4 != 0) {
        payload += '=';
      }
      final Map<String, dynamic> claims =
          jsonDecode(utf8.decode(base64.decode(payload)));
      final exp = claims['exp'];
      if (exp is! int) return false; // لا يوجد تاريخ انتهاء → نعتبره صالحاً
      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return nowSec >= exp;
    } catch (_) {
      return true; // تعذّر التحليل → نعتبره منتهياً (إجبار إعادة الدخول)
    }
  }

  // ✅ مسح البيانات
  Future<void> clearUserData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    print("🗑️ Local Data Cleared");
  }

  // ==========================================================
  // 👥 User Management (باقي الدوال كما هي)
  // ==========================================================

  Future<List<UserModel>> getAllUsers() async {
    final headers = await _getHeaders();
    final response = await http.get(Uri.parse('$baseUrl/auth/users'), headers: headers);
    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((e) => UserModel.fromJson(e)).toList();
    } else {
      throw Exception('فشل جلب المستخدمين');
    }
  }

  Future<void> createUser(Map<String, dynamic> userData) async {
    final headers = await _getHeaders();
    final response = await http.post(Uri.parse('$baseUrl/auth/register'), headers: headers, body: jsonEncode(userData));
    if (response.statusCode != 201) throw Exception(jsonDecode(response.body)['message']);
  }

  Future<void> updateUser(int id, Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.put(Uri.parse('$baseUrl/auth/users/$id'), headers: headers, body: jsonEncode(data));
    if (response.statusCode != 200) throw Exception('فشل التحديث');
  }

  Future<void> deleteUser(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(Uri.parse('$baseUrl/auth/users/$id'), headers: headers);
    if (response.statusCode != 200) throw Exception('فشل الحذف');
  }

  Future<void> updateUserPermissions(int userId, List<String> operations) async {
    final headers = await _getHeaders();
    await http.put(Uri.parse('$baseUrl/auth/users/$userId/operations'), headers: headers, body: jsonEncode({'operations': operations}));
  }

  // ==========================================================
  // ⚙️ Operations Management
  // ==========================================================

  Future<List<dynamic>> getAllSystemOperations() async {
    final headers = await _getHeaders();
    final response = await http.get(Uri.parse('$baseUrl/operations'), headers: headers);
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load operations');
    }
  }

  Future<void> createOperation(Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.post(Uri.parse('$baseUrl/operations'), headers: headers, body: json.encode(data));
    if (response.statusCode != 201) throw Exception('Failed to create operation: ${response.body}');
  }

  Future<void> updateOperation(int id, Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.put(Uri.parse('$baseUrl/operations/$id'), headers: headers, body: json.encode(data));
    if (response.statusCode != 200) throw Exception('Failed to update operation');
  }

  Future<void> deleteOperation(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(Uri.parse('$baseUrl/operations/$id'), headers: headers);
    if (response.statusCode != 200) throw Exception('Failed to delete operation');
  }

  // أضف هذه الدالة داخل كلاس ApiService
// دالة تنفيذ العمليات (تدعم JSON وتدعم الملفات وتدعم الـ action)
  Future<Map<String, dynamic>> executeOperation({
    required String opCode,
    required bool isTestEnv,
    String action = 'EXECUTE', // 🟢 تم إضافة المعامل هنا
    List<int>? fileBytes,
    String? fileName,
    String? transactionType, // 🆕 نوع الحركة (يتجاوز الافتراضي في الباكيند)
    String? targetUrl,       // 🆕 رابط T24 (يتجاوز المخزَّن)
  }) async {
    final headers = await _getHeaders();
    var uri = Uri.parse('$baseUrl/execute/$opCode');

    try {
      if (fileBytes != null) {
        // --- حالة رفع ملف (Multipart) ---
        var request = http.MultipartRequest('POST', uri);

        headers.forEach((key, value) {
          if (key != 'Content-Type') request.headers[key] = value;
        });

        request.fields['isTestEnv'] = isTestEnv.toString();
        request.fields['action'] = action; // 🟢 تمرير الإجراء للباكيند مع الملف
        if (transactionType != null && transactionType.isNotEmpty) request.fields['transactionType'] = transactionType;
        if (targetUrl != null && targetUrl.isNotEmpty) request.fields['targetUrl'] = targetUrl;

        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            fileBytes,
            filename: fileName ?? 'upload.txt',
          ),
        );

        var streamedResponse = await request.send();
        var response = await http.Response.fromStream(streamedResponse);

        if (response.statusCode == 200) {
          return jsonDecode(response.body);
        } else {
          throw Exception('Server Error: ${response.body}');
        }

      } else {
        // --- حالة عادية (JSON) ---
        final response = await http.post(
          uri,
          headers: headers,
          body: jsonEncode({
            'isTestEnv': isTestEnv,
            'action': action, // 🟢 تمرير الإجراء للباكيند
            if (transactionType != null && transactionType.isNotEmpty) 'transactionType': transactionType,
            if (targetUrl != null && targetUrl.isNotEmpty) 'targetUrl': targetUrl,
          }),
        );

        if (response.statusCode == 200) {
          return jsonDecode(response.body);
        } else {
          throw Exception('Server Error: ${response.body}');
        }
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }
  // // دالة تنفيذ العمليات (تدعم JSON وتدعم الملفات)
  // Future<Map<String, dynamic>> executeOperation({
  //   required String opCode,
  //   required bool isTestEnv,
  //   List<int>? fileBytes, // بايتات الملف (للويب والموبايل)
  //   String? fileName,
  // }) async
  // {
  //   final headers = await _getHeaders(); // لجلب التوكن
  //   var uri = Uri.parse('$baseUrl/execute/$opCode'); // الرابط يصبح: /api/execute/PAID_LEAVE
  //
  //   try {
  //     if (fileBytes != null) {
  //       // --- حالة رفع ملف (Multipart) ---
  //       var request = http.MultipartRequest('POST', uri);
  //
  //       // إضافة التوكن للهيدر
  //       headers.forEach((key, value) {
  //         if (key != 'Content-Type') request.headers[key] = value;
  //       });
  //
  //       // إضافة حقول النصوص
  //       request.fields['isTestEnv'] = isTestEnv.toString();
  //
  //       // إضافة الملف
  //       request.files.add(
  //         http.MultipartFile.fromBytes(
  //           'file', // اسم الحقل الذي ينتظره Multer في الباكيند
  //           fileBytes,
  //           filename: fileName ?? 'upload.txt',
  //         ),
  //       );
  //
  //       var streamedResponse = await request.send();
  //       var response = await http.Response.fromStream(streamedResponse);
  //
  //       if (response.statusCode == 200) {
  //         return jsonDecode(response.body);
  //       } else {
  //         throw Exception('Server Error: ${response.body}');
  //       }
  //
  //     } else {
  //       // --- حالة عادية (JSON) ---
  //       final response = await http.post(
  //         uri,
  //         headers: headers,
  //         body: jsonEncode({'isTestEnv': isTestEnv}),
  //       );
  //
  //       if (response.statusCode == 200) {
  //         return jsonDecode(response.body);
  //       } else {
  //         throw Exception('Server Error: ${response.body}');
  //       }
  //     }
  //   } catch (e) {
  //     return {'success': false, 'message': 'خطأ في الاتصال: $e'};
  //   }
  // }

  // دالة جديدة لجلب صلاحيات مستخدم معين
  Future<List<String>> getUserOperations(int userId) async {
    final headers = await _getHeaders();
    final response = await http.get(
        Uri.parse('$baseUrl/auth/users/$userId/operations'),
        headers: headers
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => e.toString()).toList();
    } else {
      throw Exception('فشل جلب الصلاحيات من السيرفر');
    }
  }
}