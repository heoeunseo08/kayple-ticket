import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';

/// 로그인 상태. 화면은 이 객체를 listen 한다.
class Session extends ChangeNotifier {
  static final Session instance = Session._();
  Session._();
  static const _key = 'kayple.auth';
  String? accessToken, refreshToken;
  UserInfo? user;
  bool get loggedIn => accessToken != null && user != null;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_key);
    if (s == null) return;
    try {
      final j = jsonDecode(s);
      accessToken = j['accessToken'];
      refreshToken = j['refreshToken'];
      user = UserInfo.fromJson(j['user']);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> set(String at, String rt, UserInfo? u) async {
    accessToken = at;
    refreshToken = rt;
    if (u != null) user = u;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode({'accessToken': at, 'refreshToken': rt, 'user': user?.toJson()}));
  }

  Future<void> clear() async {
    accessToken = refreshToken = null;
    user = null;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}
