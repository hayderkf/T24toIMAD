class UserModel {
  final int? id;
  final String username;
  final String? fullName;
  final String? role;
  final String? token;
  final List<String> operations;

  UserModel({
    this.id,
    required this.username,
    this.fullName,
    this.role,
    this.token,
    this.operations = const [],
  });

  bool get isAdmin => role == 'ADMIN';

  bool hasOperation(String opCode) => isAdmin || operations.contains(opCode);

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['USER_ID'] ?? json['id'],
      username: json['USERNAME'] ?? json['username'] ?? '',
      fullName: json['FULL_NAME'] ?? json['fullName'],
      role: json['ROLE'] ?? json['role'],
      token: json['token'],
      operations: json['operations'] != null
          ? List<String>.from(json['operations'])
          : [],
    );
  }

  // ✅ التعديل هنا: نخزن كل شيء لنستعيده لاحقاً
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'fullName': fullName,
      'role': role,
      'token': token,
      'operations': operations,
    };
  }

  // دالة مساعدة لإضافة التوكن عند الاستعادة (اختياري)
  UserModel copyWith({String? token}) {
    return UserModel(
      id: id,
      username: username,
      fullName: fullName,
      role: role,
      token: token ?? this.token,
      operations: operations,
    );
  }
}