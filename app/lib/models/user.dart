/// Model: 회원 (로그인·가입 응답의 user, GET /v1/me)
class UserInfo {
  final String id, username, name, phone, createdAt;
  UserInfo.fromJson(Map<String, dynamic> j)
      : id = j['id'] ?? '',
        username = j['username'] ?? '',
        name = j['name'] ?? '',
        phone = j['phone'] ?? '',
        createdAt = j['createdAt'] ?? '';
  Map<String, dynamic> toJson() => {'id': id, 'username': username, 'name': name, 'phone': phone, 'createdAt': createdAt};
}
